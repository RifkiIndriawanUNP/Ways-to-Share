import 'package:flutter/material.dart';

/// Panah vote dari arrow-big-up-black.svg, digambar tanpa paket tambahan.
class VoteIcon extends StatelessWidget {
  const VoteIcon({
    super.key,
    this.down = false,
    this.active = false,
    this.color,
    this.size = 22,
  });

  final bool down; // true: panah dibalik untuk downvote
  final bool active; // true: panah terisi
  final Color? color;
  final double size;

  @override
  Widget build(BuildContext context) => RotatedBox(
        quarterTurns: down ? 2 : 0,
        child: CustomPaint(
          size: Size.square(size),
          painter: _ArrowPainter(
            color ?? IconTheme.of(context).color ?? Colors.black,
            active,
          ),
        ),
      );
}

class _ArrowPainter extends CustomPainter {
  const _ArrowPainter(this.color, this.filled);

  final Color color;
  final bool filled;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 22, size.height / 22);

    final path = Path()
      ..moveTo(8.25, 17.416)
      ..cubicTo(8.25, 17.659, 8.347, 17.892, 8.519, 18.064)
      ..cubicTo(8.691, 18.236, 8.924, 18.333, 9.167, 18.333)
      ..lineTo(12.834, 18.333)
      ..cubicTo(13.077, 18.333, 13.31, 18.236, 13.482, 18.064)
      ..cubicTo(13.654, 17.892, 13.751, 17.659, 13.751, 17.416)
      ..lineTo(13.751, 11.916)
      ..cubicTo(13.751, 11.673, 13.847, 11.44, 14.019, 11.268)
      ..cubicTo(14.191, 11.096, 14.424, 10.999, 14.667, 10.999)
      ..lineTo(17.686, 10.999)
      ..cubicTo(17.814, 10.999, 17.939, 10.961, 18.046, 10.89)
      ..cubicTo(18.152, 10.819, 18.236, 10.718, 18.285, 10.599)
      ..cubicTo(18.334, 10.481, 18.347, 10.35, 18.322, 10.225)
      ..cubicTo(18.297, 10.099, 18.235, 9.983, 18.144, 9.893)
      ..lineTo(11.649, 3.397)
      ..cubicTo(11.477, 3.225, 11.244, 3.129, 11.001, 3.129)
      ..cubicTo(10.757, 3.129, 10.524, 3.225, 10.352, 3.397)
      ..lineTo(3.857, 9.893)
      ..cubicTo(3.766, 9.983, 3.704, 10.099, 3.679, 10.225)
      ..cubicTo(3.654, 10.35, 3.667, 10.481, 3.716, 10.599)
      ..cubicTo(3.765, 10.718, 3.848, 10.819, 3.955, 10.89)
      ..cubicTo(4.062, 10.961, 4.187, 10.999, 4.315, 10.999)
      ..lineTo(7.334, 10.999)
      ..cubicTo(7.577, 10.999, 7.81, 11.096, 7.982, 11.268)
      ..cubicTo(8.154, 11.44, 8.25, 11.673, 8.25, 11.916)
      ..close();

    final paint = Paint()
      ..color = color
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    if (filled) canvas.drawPath(path, paint..style = PaintingStyle.fill);
    canvas.drawPath(path, paint..style = PaintingStyle.stroke);
  }

  @override
  bool shouldRepaint(_ArrowPainter old) =>
      old.color != color || old.filled != filled;
}