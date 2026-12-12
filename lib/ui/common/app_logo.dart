import 'dart:math' as math;

import 'package:personal_expense_tracker/core/theme/app_colors.dart';
import 'package:personal_expense_tracker/core/ui.dart';

/// Masroofy mark: a wallet with a gold coin, on the brand gradient.
/// Mirrors the launcher icon (see tool/generate_icon.py).
class AppLogo extends StatelessWidget {
  const AppLogo({super.key, this.size = 72, this.withBackground = true});

  final double size;
  final bool withBackground;

  @override
  Widget build(BuildContext context) {
    return SizedBox.square(
      dimension: size,
      child: CustomPaint(painter: _LogoPainter(withBackground)),
    );
  }
}

class _LogoPainter extends CustomPainter {
  _LogoPainter(this.withBackground);

  final bool withBackground;

  @override
  void paint(Canvas canvas, Size size) {
    final u = size.width / 100;
    canvas.save();
    canvas.scale(u);

    if (withBackground) {
      final bg = RRect.fromRectAndRadius(
        const Rect.fromLTWH(0, 0, 100, 100),
        const Radius.circular(26),
      );
      canvas.drawRRect(
        bg,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: AppColors.heroGradient,
          ).createShader(const Rect.fromLTWH(0, 0, 100, 100)),
      );
    }

    // Gold card peeking out of the wallet.
    canvas.save();
    canvas.translate(50, 34);
    canvas.rotate(-10 * math.pi / 180);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(-22, -10, 42, 22),
        const Radius.circular(5),
      ),
      Paint()..color = AppColors.gold,
    );
    canvas.restore();

    // Wallet body.
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(20, 36, 60, 42),
        const Radius.circular(11),
      ),
      Paint()..color = Colors.white,
    );

    // Clasp.
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(58, 49, 26, 16),
        const Radius.circular(8),
      ),
      Paint()..color = const Color(0xFF0F766E),
    );
    canvas.drawCircle(const Offset(67, 57), 3.4, Paint()..color = AppColors.gold);

    canvas.restore();
  }

  @override
  bool shouldRepaint(_LogoPainter oldDelegate) =>
      oldDelegate.withBackground != withBackground;
}
