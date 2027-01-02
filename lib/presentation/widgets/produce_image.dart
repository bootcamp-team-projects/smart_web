import 'package:flutter/material.dart';

/// 상품 사진. 사진이 없거나 불러오지 못하면 작물 그림을 보여 준다.
class ProduceImage extends StatelessWidget {
  const ProduceImage({super.key, required this.imageUrl, required this.produce});

  final String imageUrl;
  final String produce;

  @override
  Widget build(BuildContext context) {
    final fallback = ProduceIllustration(produce: produce);
    if (imageUrl.isEmpty) {
      return fallback;
    }
    return Image.network(
      imageUrl,
      fit: BoxFit.cover,
      errorBuilder: (context, error, stackTrace) => fallback,
    );
  }
}

class ProduceIllustration extends StatelessWidget {
  const ProduceIllustration({super.key, required this.produce});

  final String produce;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: produce.isEmpty ? '상품 사진 준비 중' : '$produce 그림, 상품 사진 준비 중',
      image: true,
      child: ExcludeSemantics(
        child: ColoredBox(
          color: const Color(0xFFEFF3EA),
          child: Stack(
            fit: StackFit.expand,
            children: [
              CustomPaint(painter: _ProducePainter(produce)),
              Align(
                alignment: Alignment.bottomCenter,
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Text(
                    '사진 준비 중',
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: const Color(0xFF566158),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ProducePainter extends CustomPainter {
  const _ProducePainter(this.produce);

  final String produce;

  static const _leaf = Color(0xFF4E8A55);
  static const _stem = Color(0xFF6B4F35);

  @override
  void paint(Canvas canvas, Size size) {
    // 가로세로 100인 칸에 그리고 화면 크기에 맞춘다.
    final side = size.shortestSide * 0.78;
    canvas
      ..save()
      ..translate((size.width - side) / 2, (size.height - side) / 2 - side * 0.06)
      ..scale(side / 100);
    switch (produce) {
      case '배':
        _round(canvas, const Offset(50, 56), 31, const Color(0xFFD9AE55));
        for (final dot in const [Offset(38, 50), Offset(52, 44), Offset(62, 58), Offset(46, 66), Offset(58, 72), Offset(34, 62)]) {
          canvas.drawCircle(dot, 1.3, Paint()..color = const Color(0xFFB88A35));
        }
        _stemAt(canvas, const Offset(50, 27), const Offset(54, 12));
      case '복숭아':
        _round(canvas, const Offset(50, 56), 30, const Color(0xFFF2B8A2));
        canvas.drawArc(Rect.fromCircle(center: const Offset(50, 56), radius: 30), -0.9, 2.2, false, Paint()..color = const Color(0xFFE58E83)..style = PaintingStyle.stroke..strokeWidth = 7..strokeCap = StrokeCap.round);
        canvas.drawPath(Path()..moveTo(50, 27)..quadraticBezierTo(38, 52, 49, 82), _line(const Color(0xFFD47B70), 2.2));
        _leafAt(canvas, const Offset(50, 27), 0.3);
      case '방울토마토':
        canvas.drawPath(Path()..moveTo(22, 22)..quadraticBezierTo(50, 12, 80, 26), _line(_leaf, 3));
        for (final center in const [Offset(28, 46), Offset(54, 42), Offset(76, 54), Offset(42, 72), Offset(66, 78)]) {
          canvas.drawLine(Offset(center.dx, center.dy - 12), Offset(center.dx + 2, 20), _line(_leaf, 1.8));
          canvas.drawOval(Rect.fromCenter(center: center, width: 21, height: 26), Paint()..color = const Color(0xFFD5493A));
          canvas.drawOval(Rect.fromCenter(center: center.translate(-4, -5), width: 4, height: 7), Paint()..color = const Color(0x66FFFFFF));
          canvas.drawOval(Rect.fromCenter(center: center.translate(0, -12), width: 12, height: 4), Paint()..color = _leaf);
        }
      case '사과':
        canvas.drawPath(
          Path()
            ..moveTo(50, 34)
            ..cubicTo(34, 20, 14, 34, 19, 58)
            ..cubicTo(23, 80, 38, 92, 50, 84)
            ..cubicTo(62, 92, 77, 80, 81, 58)
            ..cubicTo(86, 34, 66, 20, 50, 34),
          Paint()..color = const Color(0xFFC8403B),
        );
        _stemAt(canvas, const Offset(50, 36), const Offset(53, 16));
        _leafAt(canvas, const Offset(53, 24), 0);
      default:
        canvas.drawLine(const Offset(50, 84), const Offset(50, 40), _line(_leaf, 3));
        _leafAt(canvas, const Offset(50, 58), 0);
        _leafAt(canvas, const Offset(50, 46), 2.4);
    }
    canvas.restore();
  }

  Paint _line(Color color, double width) => Paint()
    ..color = color
    ..style = PaintingStyle.stroke
    ..strokeWidth = width
    ..strokeCap = StrokeCap.round;

  void _round(Canvas canvas, Offset center, double radius, Color color) =>
      canvas.drawCircle(center, radius, Paint()..color = color);

  void _stemAt(Canvas canvas, Offset from, Offset to) => canvas.drawLine(from, to, _line(_stem, 3));

  void _leafAt(Canvas canvas, Offset base, double angle) {
    canvas
      ..save()
      ..translate(base.dx, base.dy)
      ..rotate(angle)
      ..drawPath(Path()..quadraticBezierTo(12, -16, 28, -10)..quadraticBezierTo(20, 4, 0, 0), Paint()..color = _leaf)
      ..restore();
  }

  @override
  bool shouldRepaint(_ProducePainter oldDelegate) => oldDelegate.produce != produce;
}
