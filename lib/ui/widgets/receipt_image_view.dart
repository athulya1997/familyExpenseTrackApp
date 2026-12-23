import 'package:material_ui/material_ui.dart';

import 'receipt_image_io.dart'
    if (dart.library.js_interop) 'receipt_image_web.dart' as impl;

class ReceiptImageView extends StatelessWidget {
  final String path;
  final double? height;

  const ReceiptImageView({super.key, required this.path, this.height});

  @override
  Widget build(BuildContext context) {
    return impl.buildReceiptImageWidget(path, height: height);
  }
}
