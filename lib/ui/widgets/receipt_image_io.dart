import 'dart:io';
import 'package:material_ui/material_ui.dart';

Widget buildReceiptImageWidget(String path, {double? height}) {
  if (path.startsWith('http://') || path.startsWith('https://')) {
    return Image.network(
      path,
      height: height,
      width: double.infinity,
      fit: BoxFit.cover,
    );
  }
  return Image.file(
    File(path),
    height: height,
    width: double.infinity,
    fit: BoxFit.cover,
  );
}
