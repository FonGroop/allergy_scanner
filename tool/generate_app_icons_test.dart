// Redraws the app icon PNGs from BrandMarkPainter.
//
//   flutter test tool/generate_app_icons_test.dart
//
// Each existing icon keeps its file name and pixel size. Android needs no
// PNGs: its adaptive icon is the vector drawable ic_launcher_foreground.xml.
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:allergy_scanner/ui/core/widgets/brand_mark.dart';
import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';

enum _Shape {
  /// Opaque full square: iOS and maskable web icons, cropped by the system.
  square,

  /// Rounded tile filling the canvas: favicon and web icons.
  rounded,

  /// Rounded tile on Apple's macOS grid, 824 of 1024 with a clear margin.
  macos,
}

void main() {
  test('generate app icons', () async {
    final targets = <(Directory, _Shape Function(String name))>[
      (
        Directory('ios/Runner/Assets.xcassets/AppIcon.appiconset'),
        (_) => _Shape.square,
      ),
      (
        Directory('macos/Runner/Assets.xcassets/AppIcon.appiconset'),
        (_) => _Shape.macos,
      ),
      (
        Directory('web/icons'),
        (name) => name.contains('maskable') ? _Shape.square : _Shape.rounded,
      ),
    ];
    final files = <(File, _Shape)>[(File('web/favicon.png'), _Shape.rounded)];
    for (final (dir, shape) in targets) {
      for (final file in dir.listSync().whereType<File>()) {
        if (file.path.endsWith('.png')) {
          files.add((file, shape(file.uri.pathSegments.last)));
        }
      }
    }
    final preview = Platform.environment['ICON_PREVIEW'];
    if (preview != null) {
      files
        ..clear()
        ..add((File(preview), _Shape.rounded));
    }
    for (final (file, shape) in files) {
      final size = preview != null ? 1024 : _pngWidth(file.readAsBytesSync());
      final rgba = await _render(size, shape);
      file.writeAsBytesSync(
        _encodePng(size, rgba, alpha: shape != _Shape.square),
      );
    }
  });
}

Future<Uint8List> _render(int size, _Shape shape) async {
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder);
  final side = size.toDouble();
  switch (shape) {
    case _Shape.square:
      const BrandMarkPainter(cornerRadius: 0).paint(canvas, Size.square(side));
    case _Shape.rounded:
      const BrandMarkPainter(
        cornerRadius: 0.22,
      ).paint(canvas, Size.square(side));
    case _Shape.macos:
      final inner = side * 824 / 1024;
      canvas.translate((side - inner) / 2, (side - inner) / 2);
      const BrandMarkPainter(
        cornerRadius: 0.225,
      ).paint(canvas, Size.square(inner));
  }
  final image = await recorder.endRecording().toImage(size, size);
  final data = await image.toByteData(
    format: ui.ImageByteFormat.rawStraightRgba,
  );
  return data!.buffer.asUint8List();
}

int _pngWidth(Uint8List png) => ByteData.sublistView(png, 16, 20).getUint32(0);

Uint8List _encodePng(int size, Uint8List rgba, {required bool alpha}) {
  final channels = alpha ? 4 : 3;
  final raw = BytesBuilder();
  for (var y = 0; y < size; y++) {
    raw.addByte(0);
    for (var x = 0; x < size; x++) {
      final i = (y * size + x) * 4;
      raw.add(rgba.sublist(i, i + channels));
    }
  }
  final header = ByteData(13)
    ..setUint32(0, size)
    ..setUint32(4, size)
    ..setUint8(8, 8)
    ..setUint8(9, alpha ? 6 : 2);
  final out = BytesBuilder()
    ..add([0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a]);
  void chunk(String type, List<int> body) {
    final typed = [...type.codeUnits, ...body];
    out
      ..add((ByteData(4)..setUint32(0, body.length)).buffer.asUint8List())
      ..add(typed)
      ..add((ByteData(4)..setUint32(0, _crc(typed))).buffer.asUint8List());
  }

  chunk('IHDR', header.buffer.asUint8List());
  chunk('IDAT', ZLibCodec(level: 9).encode(raw.takeBytes()));
  chunk('IEND', const []);
  return out.takeBytes();
}

final _crcTable = List<int>.generate(256, (n) {
  var c = n;
  for (var k = 0; k < 8; k++) {
    c = c & 1 != 0 ? 0xedb88320 ^ (c >>> 1) : c >>> 1;
  }
  return c;
});

int _crc(List<int> bytes) {
  var c = 0xffffffff;
  for (final b in bytes) {
    c = _crcTable[(c ^ b) & 0xff] ^ (c >>> 8);
  }
  return c ^ 0xffffffff;
}
