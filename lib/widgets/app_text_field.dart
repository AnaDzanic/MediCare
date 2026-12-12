import 'package:flutter/material.dart';

import '../consts/app_text.dart';

class AppTextField extends StatelessWidget {
  final String label;
  final String hint;
  final IconData icon;
  final bool obscure;
  final bool readOnly;
  final int maxLines;
  final TextEditingController? controller;
  final TextInputType? keyboardType;
  final VoidCallback? onTap;
  final bool required;
  final ValueChanged<String>? onChanged;

  const AppTextField({
    super.key,
    required this.label,
    required this.hint,
    required this.icon,
    this.obscure = false,
    this.readOnly = false,
    this.maxLines = 1,
    this.controller,
    this.keyboardType,
    this.onTap,
    this.required = false,
    this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('$label${required ? ' *' : ''}', style: AppText.label),
          const SizedBox(height: 6),
          TextField(
            controller: controller,
            onTap: onTap,
            onChanged: onChanged,
            obscureText: obscure,
            readOnly: readOnly,
            maxLines: maxLines,
            keyboardType: keyboardType,
            decoration: InputDecoration(
              hintText: hint,
              prefixIcon: Icon(icon, size: 20),
            ),
          ),
        ],
      ),
    );
  }
}
