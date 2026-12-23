import 'package:material_ui/material_ui.dart';

Widget buildReceiptImageWidget(String path, {double? height}) {
  return Image.network(
    path,
    height: height,
    width: double.infinity,
    fit: BoxFit.cover,
    errorBuilder: (_, _, _) => Container(
      height: height ?? 120,
      alignment: Alignment.center,
      child: const Text('Receipt preview unavailable'),
    ),
  );
}
