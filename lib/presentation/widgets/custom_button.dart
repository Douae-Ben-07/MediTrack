import 'package:flutter/material.dart';

import 'package:flutter/foundation.dart';

import 'medicament_card.dart' show kGreenDark;

class SeniorModeController {
  SeniorModeController._();

  static final ValueNotifier<bool> isSenior = ValueNotifier<bool>(false);

  static void activer(bool value) {
    isSenior.value = value;
  }
}

class CustomButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final Color color;
  final bool outlined;
  final bool senior;

  const CustomButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.color = kGreenDark,
    this.outlined = false,
    this.senior = false,
  });

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: SeniorModeController.isSenior,
      builder: (context, modeSenior, _) {
        final grand = senior || modeSenior;
        final fontSize = grand ? 24.0 : 16.0;
        final iconSize = grand ? 32.0 : 20.0;
        final shape = RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(grand ? 20 : 12),
        );

        final child = Padding(
          padding: EdgeInsets.symmetric(
            horizontal: 12,
            vertical: grand ? 14 : 10,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (icon != null) ...[
                Icon(icon, size: iconSize),
                const SizedBox(width: 10),
              ],
              Flexible(
                child: Text(
                  label,
                  textAlign: TextAlign.center,
                  softWrap: true,
                  style: TextStyle(
                    fontSize: fontSize,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        );

        final minimumHeight = grand ? 76.0 : 50.0;
        final buttonStyle = outlined
            ? OutlinedButton.styleFrom(
                foregroundColor: color,
                side: BorderSide(color: color, width: grand ? 3 : 1.5),
                shape: shape,
                minimumSize: Size(0, minimumHeight),
                padding: EdgeInsets.zero,
              )
            : ElevatedButton.styleFrom(
                backgroundColor: color,
                foregroundColor: Colors.white,
                elevation: 0,
                shape: shape,
                minimumSize: Size(0, minimumHeight),
                padding: EdgeInsets.zero,
              );

        return SizedBox(
          width: double.infinity,
          child: outlined
              ? OutlinedButton(
                  onPressed: onPressed,
                  style: buttonStyle,
                  child: child,
                )
              : ElevatedButton(
                  onPressed: onPressed,
                  style: buttonStyle,
                  child: child,
                ),
        );
      },
    );
  }
}
