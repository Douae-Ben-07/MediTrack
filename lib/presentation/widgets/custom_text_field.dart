import 'package:flutter/material.dart';
import 'package:easy_localization/easy_localization.dart';

import 'medicament_card.dart' show kGreenDark;
import 'custom_button.dart';

/// Champ de saisie standard avec validation.
class CustomTextField extends StatefulWidget {
  final TextEditingController? controller;
  final String label;
  final String? hint;
  final IconData? icon;
  final bool isPassword;
  final TextInputType keyboardType;
  final String? Function(String?)? validator;
  final ValueChanged<String>? onChanged;

  const CustomTextField({
    super.key,
    required this.label,
    this.controller,
    this.hint,
    this.icon,
    this.isPassword = false,
    this.keyboardType = TextInputType.text,
    this.validator,
    this.onChanged,
  });

  @override
  State<CustomTextField> createState() => _CustomTextFieldState();
}

class _CustomTextFieldState extends State<CustomTextField> {
  bool _masque = true;

  OutlineInputBorder _border(Color c, [double w = 1]) => OutlineInputBorder(
    borderRadius: BorderRadius.circular(12),
    borderSide: BorderSide(color: c, width: w),
  );

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: SeniorModeController.isSenior,
      builder: (context, senior, child) {
        final fontSize = senior ? 20.0 : 16.0;
        final iconSize = senior ? 28.0 : 22.0;

        return TextFormField(
          controller: widget.controller,
          obscureText: widget.isPassword && _masque,
          keyboardType: widget.keyboardType,
          validator: widget.validator,
          onChanged: widget.onChanged,
          style: TextStyle(fontSize: fontSize, color: Colors.black87),
          decoration: InputDecoration(
            labelText: widget.label,
            hintText: widget.hint,
            labelStyle: TextStyle(fontSize: fontSize),
            hintStyle: TextStyle(fontSize: senior ? 18 : 14),
            filled: true,
            fillColor: Colors.white,
            contentPadding: EdgeInsets.symmetric(
              horizontal: senior ? 20 : 14,
              vertical: senior ? 24 : 16,
            ),

            prefixIcon: widget.icon != null
                ? Icon(widget.icon, size: iconSize, color: kGreenDark)
                : null,

            suffixIcon: widget.isPassword
                ? IconButton(
                    icon: Icon(
                      _masque ? Icons.visibility_off : Icons.visibility,
                      size: iconSize,
                    ),
                    onPressed: () {
                      setState(() {
                        _masque = !_masque;
                      });
                    },
                  )
                : null,

            border: _border(const Color(0xFFCBD8D0)),
            enabledBorder: _border(const Color(0xFFCBD8D0)),
            focusedBorder: _border(kGreenDark, 2),
            errorBorder: _border(Colors.red),
            focusedErrorBorder: _border(Colors.red, 2),
          ),
        );
      },
    );
  }
}

/// Validateurs prêts à l'emploi.
class Validators {
  static String? requis(String? v) =>
      (v == null || v.trim().isEmpty) ? 'validator_required'.tr() : null;

  static String? email(String? v) {
    if (v == null || v.trim().isEmpty) {
      return 'validator_required'.tr();
    }

    final ok = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(v.trim());

    return ok ? null : 'validator_email_invalid'.tr();
  }

  static String? motDePasse(String? v) =>
      (v == null || v.length < 6) ? 'validator_password_min'.tr() : null;

  static String? nombre(String? v) =>
      int.tryParse(v ?? '') == null ? 'validator_number_invalid'.tr() : null;
}
