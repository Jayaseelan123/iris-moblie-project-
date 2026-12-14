import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../../../core/constants/app_colors.dart';

/// Touch-input signature pad that captures strokes and exports a PNG image.
class SignatureCapturePad extends StatefulWidget {
  const SignatureCapturePad({
    super.key,
    required this.onChanged,
    this.height = 150,
  });

  final ValueChanged<Uint8List?> onChanged;
  final double height;

  @override
  State<SignatureCapturePad> createState() => SignatureCapturePadState();
}

class SignatureCapturePadState extends State<SignatureCapturePad> {
  final List<List<Offset>> _strokes = [];
  Uint8List? _previewBytes;
  Size _canvasSize = const Size(300, 150);

  bool get hasSignature => _strokes.any((s) => s.length >= 2);

  void clear() {
    setState(() {
      _strokes.clear();
      _previewBytes = null;
    });
    widget.onChanged(null);
  }

  Future<Uint8List?> exportPng() async {
    if (!hasSignature) return null;
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    final w = _canvasSize.width <= 0 ? 300.0 : _canvasSize.width;
    final h = _canvasSize.height <= 0 ? widget.height : _canvasSize.height;

    canvas.drawRect(Rect.fromLTWH(0, 0, w, h), Paint()..color = Colors.white);

    final paint = Paint()
      ..color = AppColors.textPrimary
      ..strokeWidth = 2.6
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke;

    for (final stroke in _strokes) {
      if (stroke.length < 2) continue;
      final path = Path()..moveTo(stroke.first.dx, stroke.first.dy);
      for (var i = 1; i < stroke.length; i++) {
        path.lineTo(stroke[i].dx, stroke[i].dy);
      }
      canvas.drawPath(path, paint);
    }

    final picture = recorder.endRecording();
    final img = await picture.toImage(w.ceil(), h.ceil());
    final byteData = await img.toByteData(format: ui.ImageByteFormat.png);
    final bytes = byteData?.buffer.asUint8List();
    if (mounted) {
      setState(() => _previewBytes = bytes);
    }
    widget.onChanged(bytes);
    return bytes;
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          height: widget.height,
          width: double.infinity,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: hasSignature ? AppColors.primary : AppColors.border,
              width: hasSignature ? 1.5 : 1,
            ),
          ),
          child: LayoutBuilder(
            builder: (context, constraints) {
              _canvasSize = Size(constraints.maxWidth, constraints.maxHeight);
              return GestureDetector(
                onPanStart: (d) {
                  setState(() {
                    _strokes.add([d.localPosition]);
                  });
                },
                onPanUpdate: (d) {
                  final pos = Offset(
                    d.localPosition.dx.clamp(0, _canvasSize.width),
                    d.localPosition.dy.clamp(0, _canvasSize.height),
                  );
                  setState(() {
                    if (_strokes.isEmpty) {
                      _strokes.add([pos]);
                    } else {
                      _strokes.last.add(pos);
                    }
                  });
                },
                onPanEnd: (_) => exportPng(),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: Stack(
                    children: [
                      CustomPaint(
                        size: Size.infinite,
                        painter: _SignaturePainter(strokes: _strokes),
                      ),
                      if (!hasSignature)
                        const Center(
                          child: Text(
                            'Sign here with finger or stylus',
                            style: TextStyle(
                              fontSize: 12,
                              color: AppColors.textMuted,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 6),
        Row(
          children: [
            TextButton.icon(
              onPressed: _strokes.isEmpty ? null : clear,
              icon: const Icon(Icons.refresh_rounded, size: 16),
              label: const Text('Clear / Re-sign'),
            ),
            const Spacer(),
            if (_previewBytes != null)
              const Text(
                'Signature captured (ready for upload)',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: AppColors.success,
                ),
              ),
          ],
        ),
      ],
    );
  }
}

class _SignaturePainter extends CustomPainter {
  _SignaturePainter({required this.strokes});
  final List<List<Offset>> strokes;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = AppColors.textPrimary
      ..strokeWidth = 2.5
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke;

    for (final stroke in strokes) {
      if (stroke.length < 2) continue;
      final path = Path()..moveTo(stroke.first.dx, stroke.first.dy);
      for (var i = 1; i < stroke.length; i++) {
        path.lineTo(stroke[i].dx, stroke[i].dy);
      }
      canvas.drawPath(path, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _SignaturePainter oldDelegate) => true;
}
