import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class AppTextField extends StatelessWidget {
  const AppTextField({
    super.key,
    required this.controller,
    required this.label,
    this.inputFormatters,
  });
  final TextEditingController controller;
  final String label;
  final List<TextInputFormatter>? inputFormatters;

  /// Untuk employee_id: huruf dan angka saja.
  static final alphanumeric = FilteringTextInputFormatter.allow(
    RegExp('[a-zA-Z0-9]'),
  );

  @override
  Widget build(BuildContext context) => TextField(
    controller: controller,
    inputFormatters: inputFormatters,
    decoration: InputDecoration(labelText: label),
  );
}
