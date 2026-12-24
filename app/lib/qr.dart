// A QR code, as squares computed in Rust (`qrCode`): to show a device
// code or an invitation for another device to scan.

import 'package:material_ui/material_ui.dart';

import 'src/rust/api/members.dart';

class QrView extends StatelessWidget {
  const QrView(this.text, {super.key, this.size = 220});

  final String text;
  final double size;

  @override
  Widget build(BuildContext context) {
    return FutureBuilder(
      future: qrCode(text: text),
      builder: (context, snapshot) {
        final matrix = snapshot.data;
        return SizedBox.square(
          dimension: size,
          // Dark on white whatever the theme, as scanners expect.
          child: matrix == null
              ? null
              : ColoredBox(
                  color: Colors.white,
                  child: CustomPaint(painter: _QrPainter(matrix)),
                ),
        );
      },
    );
  }
}

/// Paints the dark squares, with a margin of 4 squares (the quiet zone
/// scanners need).
// A `CustomPainter` draws on a canvas, like overriding paintEvent in Qt.
class _QrPainter extends CustomPainter {
  _QrPainter(this.matrix);

  final QrMatrix matrix;

  @override
  void paint(Canvas canvas, Size size) {
    final count = matrix.size + 8;
    final square = size.width / count;
    final dark = Paint()..color = Colors.black;
    for (var row = 0; row < matrix.size; row++) {
      for (var column = 0; column < matrix.size; column++) {
        if (matrix.dark[row * matrix.size + column]) {
          canvas.drawRect(
            Rect.fromLTWH(
              (column + 4) * square,
              (row + 4) * square,
              square,
              square,
            ),
            dark,
          );
        }
      }
    }
  }

  @override
  bool shouldRepaint(_QrPainter old) => old.matrix != matrix;
}
