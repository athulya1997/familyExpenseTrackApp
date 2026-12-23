import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/utils/date_formatter.dart';
import '../../../core/utils/split_calculator.dart';
import '../../../models/expense_model.dart';
import '../../../providers/app_providers.dart';
import '../../widgets/receipt_image_view.dart';

class AddEditExpenseScreen extends ConsumerStatefulWidget {
  final Expense? existingExpense;
  final VoidCallback? onSavedNavigateHome;

  const AddEditExpenseScreen({
    super.key,
    this.existingExpense,
    this.onSavedNavigateHome,
  });

  @override
  ConsumerState<AddEditExpenseScreen> createState() =>
      _AddEditExpenseScreenState();
}

class _AddEditExpenseScreenState extends ConsumerState<AddEditExpenseScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleCtrl = TextEditingController();
  final _amountCtrl = TextEditingController();
  final _descCtrl = TextEditingController();

  String? _categoryId;
  String? _paidByMemberId;
  SplitType _splitType = SplitType.equal;
  DateTime _selectedDate = DateTime.now();
  TimeOfDay _selectedTime = TimeOfDay.now();
  String? _receiptPath;
  bool _isSaving = false;

  final Set<String> _selectedMemberIds = {};
  final Map<String, TextEditingController> _customAmountCtrls = {};
  final Map<String, TextEditingController> _percentCtrls = {};

  @override
  void initState() {
    super.initState();
    final ws = ref.read(familyWorkspaceProvider);
    final user = ref.read(authControllerProvider).user;
    final exp = widget.existingExpense;

    if (exp != null) {
      _titleCtrl.text = exp.title;
      _amountCtrl.text = (exp.amountPaise / 100.0).toStringAsFixed(2);
      _descCtrl.text = exp.description ?? '';
      _categoryId = exp.categoryId;
      _paidByMemberId = exp.paidByMemberId;
      _splitType = exp.splitType;
      _selectedDate = exp.expenseDate;
      _selectedTime = TimeOfDay.fromDateTime(exp.expenseDate);
      _receiptPath = exp.receiptPath;

      final existingSplits = ws.splitsForExpense(exp.id);
      for (final s in existingSplits) {
        _selectedMemberIds.add(s.memberId);
        _customAmountCtrls[s.memberId] = TextEditingController(
          text: (s.amountPaise / 100.0).toStringAsFixed(2),
        );
        _percentCtrls[s.memberId] = TextEditingController(
          text: (s.percentage ?? 0).toStringAsFixed(2),
        );
      }
    } else {
      if (ws.categories.isNotEmpty) {
        _categoryId = ws.categories.first.id;
      }
      final currentMember = ws.memberForUser(user?.id);
      if (currentMember != null) {
        _paidByMemberId = currentMember.id;
      } else if (ws.members.isNotEmpty) {
        _paidByMemberId = ws.members.first.id;
      }
      for (final m in ws.members) {
        _selectedMemberIds.add(m.id);
      }
    }

    for (final m in ws.members) {
      _customAmountCtrls.putIfAbsent(m.id, () => TextEditingController());
      _percentCtrls.putIfAbsent(m.id, () => TextEditingController());
    }
    _reseedAutoPercentages();
  }

  void _reseedAutoPercentages() {
    if (_selectedMemberIds.isEmpty) return;
    final pct = 100.0 / _selectedMemberIds.length;
    for (final id in _selectedMemberIds) {
      final ctrl = _percentCtrls[id];
      if (ctrl != null && ctrl.text.trim().isEmpty) {
        ctrl.text = pct.toStringAsFixed(2);
      }
    }
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _amountCtrl.dispose();
    _descCtrl.dispose();
    for (final c in _customAmountCtrls.values) {
      c.dispose();
    }
    for (final c in _percentCtrls.values) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (picked != null) {
      setState(() => _selectedDate = picked);
    }
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _selectedTime,
    );
    if (picked != null) {
      setState(() => _selectedTime = picked);
    }
  }

  Future<void> _pickReceipt(ImageSource source) async {
    try {
      final picker = ImagePicker();
      final file = await picker.pickImage(
        source: source,
        maxWidth: 1600,
        imageQuality: 85,
      );
      if (file != null) {
        setState(() => _receiptPath = file.path);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not pick receipt image: $e')),
        );
      }
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final amountPaise = CurrencyFormatter.tryParseToPaise(_amountCtrl.text);
    if (amountPaise == null || amountPaise <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter a valid INR amount greater than â‚¹0.')),
      );
      return;
    }
    if (_categoryId == null || _paidByMemberId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Select category and payer.')),
      );
      return;
    }
    if (_selectedMemberIds.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Select at least one member to split with.')),
      );
      return;
    }

    final customMap = <String, int>{};
    final pctMap = <String, double>{};
    for (final id in _selectedMemberIds) {
      customMap[id] =
          CurrencyFormatter.tryParseToPaise(_customAmountCtrls[id]?.text ?? '') ??
              0;
      pctMap[id] =
          double.tryParse((_percentCtrls[id]?.text ?? '').trim()) ?? 0.0;
    }

    final expenseDate = DateTime(
      _selectedDate.year,
      _selectedDate.month,
      _selectedDate.day,
      _selectedTime.hour,
      _selectedTime.minute,
    );

    setState(() => _isSaving = true);
    try {
      await ref.read(familyWorkspaceProvider.notifier).saveExpense(
            existing: widget.existingExpense,
            title: _titleCtrl.text,
            amountPaise: amountPaise,
            categoryId: _categoryId!,
            description: _descCtrl.text,
            paidByMemberId: _paidByMemberId!,
            splitType: _splitType,
            splitMemberIds: _selectedMemberIds.toList(),
            customAmountsPaise: customMap,
            percentages: pctMap,
            expenseDate: expenseDate,
            receiptSourcePath: _receiptPath,
          );

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            widget.existingExpense == null
                ? 'Expense saved (${CurrencyFormatter.formatPaise(amountPaise)})'
                : 'Expense updated',
          ),
        ),
      );
      if (widget.onSavedNavigateHome != null) {
        _resetFormAfterAdd();
        widget.onSavedNavigateHome!();
      } else {
        Navigator.of(context).pop();
      }
    } on SplitCalculationException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.message)),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error saving expense: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  void _resetFormAfterAdd() {
    _titleCtrl.clear();
    _amountCtrl.clear();
    _descCtrl.clear();
    _receiptPath = null;
    _splitType = SplitType.equal;
    _selectedDate = DateTime.now();
    _selectedTime = TimeOfDay.now();
    for (final c in _customAmountCtrls.values) {
      c.clear();
    }
  }

  @override
  Widget build(BuildContext context) {
    final ws = ref.watch(familyWorkspaceProvider);
    final members = ws.members;
    final categories = ws.categories;
    final totalPaise = CurrencyFormatter.tryParseToPaise(_amountCtrl.text) ?? 0;

    if (categories.isEmpty || members.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: const Text('Add Expense')),
        body: const Center(
          child: Text('Please ensure your family has members and categories.'),
        ),
      );
    }

    // Live split preview
    Map<String, int>? previewSplits;
    String? previewError;
    if (totalPaise > 0 && _selectedMemberIds.isNotEmpty) {
      try {
        final customMap = <String, int>{};
        final pctMap = <String, double>{};
        for (final id in _selectedMemberIds) {
          customMap[id] = CurrencyFormatter.tryParseToPaise(
                _customAmountCtrls[id]?.text ?? '',
              ) ??
              0;
          pctMap[id] =
              double.tryParse((_percentCtrls[id]?.text ?? '').trim()) ?? 0.0;
        }
        previewSplits = SplitCalculator.calculatePaiseSplits(
          totalPaise: totalPaise,
          splitType: _splitType,
          memberIds: _selectedMemberIds.toList(),
          customAmountsPaise: customMap,
          percentages: pctMap,
        );
      } on SplitCalculationException catch (e) {
        previewError = e.message;
      }
    }

    final formattedDate = DateFormatter.formatDate(_selectedDate);
    final formattedTime = DateFormatter.formatTime(
      DateTime(2026, 1, 1, _selectedTime.hour, _selectedTime.minute),
    );

    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.existingExpense == null ? 'Add Expense' : 'Edit Expense',
        ),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
          children: [
            // Amount Input Card
            Card(
              color: AppColors.navyPrimary,
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Amount (INR)',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.8),
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextFormField(
                      controller: _amountCtrl,
                      onChanged: (_) => setState(() {}),
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 28,
                        fontWeight: FontWeight.w800,
                      ),
                      decoration: InputDecoration(
                        filled: true,
                        fillColor: Colors.white.withValues(alpha: 0.08),
                        prefixText: 'â‚¹ ',
                        prefixStyle: const TextStyle(
                          color: AppColors.tealAccent,
                          fontSize: 28,
                          fontWeight: FontWeight.w800,
                        ),
                        hintText: '0.00',
                        hintStyle: TextStyle(
                          color: Colors.white.withValues(alpha: 0.35),
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: BorderSide.none,
                        ),
                      ),
                      validator: (v) {
                        final p = CurrencyFormatter.tryParseToPaise(v ?? '');
                        if (p == null || p <= 0) return 'Enter a valid amount';
                        return null;
                      },
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),

            TextFormField(
              controller: _titleCtrl,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: 'Expense Title',
                hintText: 'e.g. Monthly Groceries',
                prefixIcon: Icon(Icons.edit_note_rounded),
              ),
              validator: (v) => (v == null || v.trim().isEmpty)
                  ? 'Enter an expense title'
                  : null,
            ),
            const SizedBox(height: 12),

            DropdownButtonFormField<String>(
              initialValue: categories.any((c) => c.id == _categoryId)
                  ? _categoryId
                  : categories.first.id,
              decoration: const InputDecoration(
                labelText: 'Category',
                prefixIcon: Icon(Icons.category_rounded),
              ),
              items: categories
                  .map(
                    (c) => DropdownMenuItem(
                      value: c.id,
                      child: Row(
                        children: [
                          Icon(c.icon, color: c.color, size: 18),
                          const SizedBox(width: 10),
                          Text(c.name),
                        ],
                      ),
                    ),
                  )
                  .toList(),
              onChanged: (val) => setState(() => _categoryId = val),
            ),
            const SizedBox(height: 12),

            Row(
              children: [
                Expanded(
                  child: InkWell(
                    onTap: _pickDate,
                    borderRadius: BorderRadius.circular(14),
                    child: InputDecorator(
                      decoration: const InputDecoration(
                        labelText: 'Date (DD/MM/YYYY)',
                        prefixIcon: Icon(Icons.calendar_today_rounded, size: 18),
                      ),
                      child: Text(formattedDate),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: InkWell(
                    onTap: _pickTime,
                    borderRadius: BorderRadius.circular(14),
                    child: InputDecorator(
                      decoration: const InputDecoration(
                        labelText: 'Time (12-Hour)',
                        prefixIcon: Icon(Icons.access_time_rounded, size: 18),
                      ),
                      child: Text(formattedTime),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),

            DropdownButtonFormField<String>(
              initialValue: members.any((m) => m.id == _paidByMemberId)
                  ? _paidByMemberId
                  : members.first.id,
              decoration: const InputDecoration(
                labelText: 'Paid By (Family Member)',
                prefixIcon: Icon(Icons.account_balance_wallet_outlined),
              ),
              items: members
                  .map(
                    (m) => DropdownMenuItem(
                      value: m.id,
                      child: Text(
                        m.relationLabel != null
                            ? '${m.displayName} (${m.relationLabel})'
                            : m.displayName,
                      ),
                    ),
                  )
                  .toList(),
              onChanged: (val) => setState(() => _paidByMemberId = val),
            ),
            const SizedBox(height: 12),

            TextFormField(
              controller: _descCtrl,
              maxLines: 2,
              decoration: const InputDecoration(
                labelText: 'Description / Notes (Optional)',
                prefixIcon: Icon(Icons.notes_rounded),
              ),
            ),
            const SizedBox(height: 16),

            // Split Configuration Card
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Split Between',
                          style:
                              Theme.of(context).textTheme.titleMedium?.copyWith(
                                    fontWeight: FontWeight.w700,
                                  ),
                        ),
                        TextButton(
                          onPressed: () {
                            setState(() {
                              if (_selectedMemberIds.length == members.length) {
                                _selectedMemberIds
                                  ..clear()
                                  ..add(members.first.id);
                              } else {
                                _selectedMemberIds
                                    .addAll(members.map((m) => m.id));
                              }
                            });
                          },
                          child: Text(
                            _selectedMemberIds.length == members.length
                                ? 'Reset'
                                : 'Select All',
                          ),
                        ),
                      ],
                    ),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: members.map((m) {
                        final selected = _selectedMemberIds.contains(m.id);
                        return FilterChip(
                          selected: selected,
                          label: Text(
                            m.relationLabel != null
                                ? '${m.displayName} (${m.relationLabel})'
                                : m.displayName,
                          ),
                          onSelected: (val) {
                            setState(() {
                              if (val) {
                                _selectedMemberIds.add(m.id);
                              } else if (_selectedMemberIds.length > 1) {
                                _selectedMemberIds.remove(m.id);
                              }
                            });
                          },
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Split Type',
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                    ),
                    const SizedBox(height: 8),
                    SegmentedButton<SplitType>(
                      segments: SplitType.values
                          .map(
                            (t) => ButtonSegment(
                              value: t,
                              label: Text(t.label),
                            ),
                          )
                          .toList(),
                      selected: {_splitType},
                      onSelectionChanged: (set) {
                        setState(() {
                          _splitType = set.first;
                          if (_splitType == SplitType.percentage) {
                            _reseedAutoPercentages();
                          }
                        });
                      },
                    ),
                    const SizedBox(height: 14),
                    ...members
                        .where((m) => _selectedMemberIds.contains(m.id))
                        .map((m) {
                      final sharePaise = previewSplits?[m.id];
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: Row(
                          children: [
                            Expanded(
                              flex: 3,
                              child: Text(
                                m.displayName,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                            if (_splitType == SplitType.equal)
                              Text(
                                sharePaise != null
                                    ? CurrencyFormatter.formatPaise(sharePaise)
                                    : 'â‚¹0.00',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.tealPrimary,
                                ),
                              ),
                            if (_splitType == SplitType.custom)
                              Expanded(
                                flex: 2,
                                child: TextFormField(
                                  controller: _customAmountCtrls[m.id],
                                  onChanged: (_) => setState(() {}),
                                  keyboardType:
                                      const TextInputType.numberWithOptions(
                                    decimal: true,
                                  ),
                                  decoration: const InputDecoration(
                                    prefixText: 'â‚¹',
                                    isDense: true,
                                    hintText: '0.00',
                                  ),
                                ),
                              ),
                            if (_splitType == SplitType.percentage) ...[
                              Expanded(
                                flex: 2,
                                child: TextFormField(
                                  controller: _percentCtrls[m.id],
                                  onChanged: (_) => setState(() {}),
                                  keyboardType:
                                      const TextInputType.numberWithOptions(
                                    decimal: true,
                                  ),
                                  decoration: const InputDecoration(
                                    suffixText: '%',
                                    isDense: true,
                                    hintText: '0',
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                sharePaise != null
                                    ? CurrencyFormatter.formatPaise(sharePaise)
                                    : '-',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 12.5,
                                  color: AppColors.tealPrimary,
                                ),
                              ),
                            ],
                          ],
                        ),
                      );
                    }),
                    if (previewError != null)
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: AppColors.error.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          previewError,
                          style: const TextStyle(
                            color: AppColors.error,
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Receipt Upload Card
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Receipt Image (Optional)',
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                    ),
                    const SizedBox(height: 10),
                    if (_receiptPath != null) ...[
                      ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: ReceiptImageView(
                          path: _receiptPath!,
                          height: 160,
                        ),
                      ),
                      const SizedBox(height: 8),
                    ],
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () => _pickReceipt(ImageSource.gallery),
                            icon: const Icon(Icons.photo_library_outlined),
                            label: const Text('Gallery'),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () => _pickReceipt(ImageSource.camera),
                            icon: const Icon(Icons.camera_alt_outlined),
                            label: const Text('Camera'),
                          ),
                        ),
                        if (_receiptPath != null)
                          IconButton(
                            tooltip: 'Remove Receipt',
                            onPressed: () =>
                                setState(() => _receiptPath = null),
                            icon: const Icon(
                              Icons.delete_outline,
                              color: AppColors.error,
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 22),

            FilledButton.icon(
              onPressed: _isSaving ? null : _save,
              icon: _isSaving
                  ? const SizedBox(
                      height: 18,
                      width: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(Icons.check_rounded),
              label: Text(
                widget.existingExpense == null
                    ? 'Save Expense'
                    : 'Update Expense',
              ),
            ),
          ],
        ),
      ),
    );
  }
}
