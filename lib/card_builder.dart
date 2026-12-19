import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:qr_flutter/qr_flutter.dart';

/// Membuat gambar kartu dari template (591 x 1004 px), dirender 2x.
class CardBuilder {
  static const double _w = 591;
  static const double _h = 1004;
  static const double _scale = 2;
  static const _ink = Color(0xFF12223A);
  static const _yellow = Color(0xFFF0CF42);

  static Future<ui.Image> _asset(String path) async {
    final data = await rootBundle.load(path);
    final codec = await ui.instantiateImageCodec(data.buffer.asUint8List());
    return (await codec.getNextFrame()).image;
  }

  static Future<Uint8List> _render(
      String asset, void Function(Canvas c) draw) async {
    final bg = await _asset(asset);
    final rec = ui.PictureRecorder();
    final c = Canvas(rec);
    c.scale(_scale);
    c.drawImageRect(
      bg,
      Rect.fromLTWH(0, 0, bg.width.toDouble(), bg.height.toDouble()),
      const Rect.fromLTWH(0, 0, _w, _h),
      Paint()..filterQuality = FilterQuality.high,
    );
    draw(c);
    final img = await rec
        .endRecording()
        .toImage((_w * _scale).round(), (_h * _scale).round());
    final bd = await img.toByteData(format: ui.ImageByteFormat.png);
    return bd!.buffer.asUint8List();
  }

  /// Teks rata tengah; ukuran font mengecil otomatis jika terlalu panjang.
  static void _text(
    Canvas c,
    String s,
    double cy, {
    required double size,
    required FontWeight weight,
    Color color = _ink,
    double maxW = 480,
    double minSize = 16,
  }) {
    var fs = size;
    TextPainter make(double f) => TextPainter(
          text: TextSpan(
            text: s,
            style: TextStyle(
                fontFamily: 'Poppins',
                fontSize: f,
                fontWeight: weight,
                color: color,
                height: 1.2),
          ),
          textDirection: TextDirection.ltr,
          maxLines: 1,
          ellipsis: '…',
        );
    var tp = make(fs)..layout(maxWidth: 10000);
    while (tp.width > maxW && fs > minSize) {
      fs -= 1;
      tp = make(fs)..layout(maxWidth: 10000);
    }
    tp.layout(maxWidth: maxW);
    tp.paint(c, Offset((_w - tp.width) / 2, cy - tp.height / 2));
  }

  static Future<Uint8List> front({
    required String nama,
    required String nim,
    required String fakultas,
    required String jurusan,
    required String code,
  }) {
    return _render('assets/card/front.png', (c) {
      // QR
      const qrSize = 244.0;
      final qr = QrPainter(
        data: code,
        version: QrVersions.auto,
        gapless: true,
      );
      c.save();
      c.translate((_w - qrSize) / 2, 296);
      qr.paint(c, const Size(qrSize, qrSize));
      c.restore();

      _text(c, nama, 626, size: 50, weight: FontWeight.w700, maxW: 490);
      _text(c, 'NIM', 690, size: 24, weight: FontWeight.w700);
      _text(c, nim, 718, size: 24, weight: FontWeight.w400);
      _text(c, 'Fakultas', 768, size: 24, weight: FontWeight.w700);
      _text(c, fakultas, 797, size: 24, weight: FontWeight.w400);
      _text(c, 'Jurusan', 847, size: 24, weight: FontWeight.w700);
      _text(c, jurusan, 876, size: 24, weight: FontWeight.w400);
    });
  }

  static Future<Uint8List> back({required String nim}) {
    return _render('assets/card/back.png', (c) {
      final tp = TextPainter(
        text: TextSpan(
          text: 'NIM: $nim',
          style: const TextStyle(
              fontFamily: 'Poppins',
              fontSize: 26,
              fontWeight: FontWeight.w700,
              color: _ink,
              height: 1.2),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      final w = tp.width + 30;
      final rect = Rect.fromCenter(
          center: Offset(_w / 2, 880), width: w, height: 48);
      c.drawRRect(
        RRect.fromRectAndRadius(rect, const Radius.circular(4)),
        Paint()..color = _yellow,
      );
      tp.paint(c, Offset(rect.left + 15, rect.center.dy - tp.height / 2));
    });
  }
}
