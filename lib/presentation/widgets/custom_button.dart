import 'package:flutter/material.dart';

import 'medicament_card.dart' show kGreenDark;

// ===============================
// CONTRÔLEUR GLOBAL MODE SENIOR
// ===============================

class SeniorModeController {
  SeniorModeController._();

  static final ValueNotifier<bool> isSenior = ValueNotifier<bool>(false);

  static void activer(bool value) {
    isSenior.value = value;
  }
}

// ===============================
// BOUTON RÉUTILISABLE
// ===============================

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

        final height = grand ? 76.0 : 50.0;
        final fontSize = grand ? 24.0 : 16.0;
        final iconSize = grand ? 32.0 : 20.0;

        final shape = RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(grand ? 20 : 12),
        );

        final child = Row(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(icon, size: iconSize),
              const SizedBox(width: 10),
            ],
            Flexible(
              child: Text(
                label,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: fontSize,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        );

        return SizedBox(
          width: double.infinity,
          height: height,
          child: outlined
              ? OutlinedButton(
                  onPressed: onPressed,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: color,
                    side: BorderSide(color: color, width: grand ? 3 : 1.5),
                    shape: shape,
                  ),
                  child: child,
                )
              : ElevatedButton(
                  onPressed: onPressed,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: color,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: shape,
                  ),
                  child: child,
                ),
        );
      },
    );
  }
}
