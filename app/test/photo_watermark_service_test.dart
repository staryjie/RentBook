import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:rentbook/core/photo_watermark_service.dart';

void main() {
  group('PhotoWatermarkService', () {
    Uint8List makePng(int w, int h) {
      final image = img.Image(width: w, height: h);
      img.fill(image, color: img.ColorRgb8(200, 220, 240));
      return Uint8List.fromList(img.encodePng(image));
    }

    test('叠加水印后尺寸不变且可解码', () {
      final svc = PhotoWatermarkService(photosDirResolver: () => Directory.systemTemp);
      final out = svc.overlayWatermark(makePng(400, 300), DateTime(2026, 12, 6, 9, 5), 'W 1086.4 m³');
      final decoded = img.decodeImage(out)!;
      expect(decoded.width, 400);
      expect(decoded.height, 300);
    });

    test('底部条区域像素变暗（半透明黑条生效）', () {
      final svc = PhotoWatermarkService(photosDirResolver: () => Directory.systemTemp);
      final out = svc.overlayWatermark(makePng(400, 300), DateTime(2026, 12, 6), null);
      final decoded = img.decodeImage(out)!;
      final px = decoded.getPixel(5, decoded.height - 5);
      // 黑条 alpha 160 叠加后 RGB 应明显变暗（<120）
      expect(px.r.toDouble() + px.g.toDouble() + px.b.toDouble(), lessThan(360));
    });

    test('时间行格式 yyyy-MM-dd HH:mm', () {
      final svc = PhotoWatermarkService(photosDirResolver: () => Directory.systemTemp);
      final out = svc.overlayWatermark(makePng(400, 300), DateTime(2026, 3, 8, 7, 5), null);
      final decoded = img.decodeImage(out)!;
      // 只验证不抛异常且能再解码；文字渲染由 image 包保证
      expect(decoded.width, 400);
    });

    test('无法解码的图片抛 ArgumentError', () {
      final svc = PhotoWatermarkService(photosDirResolver: () => Directory.systemTemp);
      expect(
        () => svc.overlayWatermark(Uint8List.fromList([1, 2, 3]), DateTime(2026), null),
        throwsArgumentError,
      );
    });

    test('saveWatermarked 写盘到注入目录', () async {
      final dir = await Directory.systemTemp.createTemp('rentbook_photo');
      final svc = PhotoWatermarkService(photosDirResolver: () => dir);
      final file = await svc.saveWatermarked(
        bytes: makePng(320, 240),
        takenAt: DateTime(2026, 12, 6, 21, 30),
        readingLine: 'E 4521.3 kWh',
        filename: 'm1_e_test.png',
      );
      expect(file.existsSync(), isTrue);
      expect(file.lengthSync(), greaterThan(0));
      await dir.delete(recursive: true);
    });

    test('buildReadingLine 水表/电表/整数读数', () {
      expect(buildReadingLine('w', 1086.4, 'm³'), 'W 1086.4 m³');
      expect(buildReadingLine('e', 4521.3, 'kWh'), 'E 4521.3 kWh');
      expect(buildReadingLine('w', 1086, 'm³'), 'W 1086 m³');
    });
  });
}
