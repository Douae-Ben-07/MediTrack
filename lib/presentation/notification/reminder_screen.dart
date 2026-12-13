import 'package:flutter/material.dart';
import 'package:easy_localization/easy_localization.dart';

import '../widgets/custom_button.dart' show SeniorModeController;

class ReminderScreen extends StatelessWidget {
  const ReminderScreen({
    super.key,
    this.medicamentName = '',
    this.dosage = '',
    this.onTaken,
    this.onIgnore,
  });

  final String medicamentName;
  final String dosage;
  final VoidCallback? onTaken;
  final VoidCallback? onIgnore;

  static const Color _green = Color(0xFF087A4B);
  static const Color _background = Color(0xFFEEF8F4);
  static const Color _grey = Color(0xFFDDE2E0);
  static const Color _yellow = Color(0xFFF2D80F);

  void _close(BuildContext context, VoidCallback? callback) {
    callback?.call();
    Navigator.of(context).maybePop();
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: SeniorModeController.isSenior,
      builder: (context, senior, _) {
        return Scaffold(
          backgroundColor: _background,
          body: SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) {
                return SingleChildScrollView(
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      minHeight: constraints.maxHeight,
                    ),
                    child: IntrinsicHeight(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 24),
                        child: Column(
                          children: [
                            const Spacer(flex: 2),

                            _bell(senior),

                            SizedBox(height: senior ? 30 : 20),

                            Text(
                              'reminder_title'.tr(),
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: senior ? 34 : 20,
                                fontWeight: FontWeight.w800,
                                height: 1.3,
                                color: Colors.black,
                              ),
                            ),

                            SizedBox(height: senior ? 38 : 28),

                            _card(senior),

                            const Spacer(flex: 2),

                            _button(
                              senior: senior,
                              color: _green,
                              textColor: Colors.white,
                              onTap: () => _close(context, onTaken),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Text(
                                    'reminder_taken'.tr(),
                                    style: TextStyle(
                                      fontSize: senior ? 26 : 17,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Icon(Icons.check, size: senior ? 32 : 22),
                                ],
                              ),
                            ),

                            const SizedBox(height: 14),

                            _button(
                              senior: senior,
                              color: _grey,
                              textColor: Colors.black,
                              onTap: () => _close(context, onIgnore),
                              child: Text(
                                'reminder_ignore'.tr(),
                                style: TextStyle(
                                  fontSize: senior ? 26 : 17,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),

                            const SizedBox(height: 30),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        );
      },
    );
  }

  Widget _button({
    required bool senior,
    required Color color,
    required Color textColor,
    required VoidCallback onTap,
    required Widget child,
  }) {
    return SizedBox(
      width: double.infinity,
      height: senior ? 82 : 48,
      child: ElevatedButton(
        onPressed: onTap,
        style: ElevatedButton.styleFrom(
          backgroundColor: color,
          foregroundColor: textColor,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(30),
          ),
        ),
        child: child,
      ),
    );
  }

  Widget _card(bool senior) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(horizontal: 18, vertical: senior ? 28 : 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
      ),
      child: Row(
        children: [
          Transform.rotate(
            angle: -0.6,
            child: Icon(
              Icons.medication_rounded,
              size: senior ? 48 : 26,
              color: const Color(0xFF3B82F6),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  medicamentName,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: senior ? 28 : 16,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Text(
                  dosage,
                  style: TextStyle(
                    fontSize: senior ? 27 : 16,
                    fontWeight: FontWeight.w800,
                    color: _green,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _bell(bool senior) {
    return SizedBox(
      width: 180,
      height: senior ? 165 : 115,
      child: Stack(
        alignment: Alignment.center,
        children: [
          CustomPaint(
            size: const Size(180, 125),
            painter: _RaysPainter(_yellow),
          ),
          Icon(
            Icons.notifications_none_rounded,
            size: senior ? 130 : 85,
            color: _green,
          ),
        ],
      ),
    );
  }
}

class _RaysPainter extends CustomPainter {
  _RaysPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;

    final w = size.width;
    final h = size.height;

    for (final side in [1.0, -1.0]) {
      double x(double value) => side == 1 ? w * value : w * (1 - value);

      canvas.drawLine(Offset(x(.08), h * .22), Offset(x(.24), h * .28), paint);
      canvas.drawLine(Offset(x(.02), h * .40), Offset(x(.20), h * .42), paint);
      canvas.drawLine(Offset(x(.10), h * .58), Offset(x(.24), h * .54), paint);
    }
  }

  @override
  bool shouldRepaint(covariant _RaysPainter oldDelegate) {
    return oldDelegate.color != color;
  }
}
