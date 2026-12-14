import 'dart:io';
import 'dart:typed_data';

import 'package:image/image.dart' as img;
import 'package:path/path.dart' as p;

/// 读数照片水印服务（纯 Dart，image 包后处理）。
///
/// 在照片底部绘制半透明黑条，写入两行水印：
/// - 时间行：`yyyy-MM-dd HH:mm`（不可关闭）
/// - 读数行：`W 1086.4 m3` / `E 4521.3 kWh`（数字行为主；arial 位图字体不含中文，
///   也不含上标 ³，故标签用 W/E、单位用 m3）
/// 位置水印默认关闭（隐私），本期不实现 GPS。
///
/// F43：字号按图片宽度自适应——位图字体 arial14 在 1600px 宽的原图上
/// 缩到 168px 预览时不足 2px，用户完全看不见。按宽度选 arial14/24/48，
/// 保证缩略图上水印仍可读。
class PhotoWatermarkService {
  final Directory Function() photosDirResolver;

  /// [photosDirResolver] 返回照片存放目录（默认 Documents/photos），便于测试注入。
  PhotoWatermarkService({Directory Function()? photosDirResolver})
      : photosDirResolver = photosDirResolver ?? _defaultPhotosDir;

  static Directory _defaultPhotosDir() {
    // 由调用方（repository/ui 层）在 iOS/Android 上用 path_provider 解析；
    // 这里只做兜底，正常路径不会被使用。
    return Directory('photos');
  }

  /// 为照片叠加水印并写盘，返回 [File]。
  ///
  /// [bytes] 原图（JPEG/PNG 均可）；[takenAt] 拍摄时间（相册无拍摄时间时传录入时间）；
  /// [readingLine] 读数行文本，如 `W 1086.4 m³`；传 null 则只有时间行。
  Future<File> saveWatermarked({
    required Uint8List bytes,
    required DateTime takenAt,
    String? readingLine,
    required String filename,
  }) async {
    final watermarked = overlayWatermark(bytes, takenAt, readingLine);
    final dir = photosDirResolver();
    if (!dir.existsSync()) dir.createSync(recursive: true);
    final file = File(p.join(dir.path, filename));
    await file.writeAsBytes(watermarked, flush: true);
    return file;
  }

  /// 纯内存版水印叠加，返回 PNG 字节（可单测）。
  ///
  /// 底部黑色半透明条高度约 = 图高/12（最少 64px），白字绘制。
  Uint8List overlayWatermark(Uint8List bytes, DateTime takenAt, String? readingLine) {
    final decoded = img.decodeImage(bytes);
    if (decoded == null) {
      throw ArgumentError('无法解码图片（仅支持 JPEG/PNG）');
    }
    final timeLine = _formatTime(takenAt);
    // F43：按原图宽度挑位图字体——宽图用 arial48，避免缩略后字小到看不见。
    // arial 位图字体只有 14/24/48 三档，均不含中文，标签用 W/E、单位用 m3。
    final img.BitmapFont font = decoded.width >= 1200
        ? img.arial48
        : decoded.width >= 640
            ? img.arial24
            : img.arial14;
    final lineH = font.lineHeight + 8;
    final lines = readingLine == null ? [timeLine] : [timeLine, readingLine];
    final barH = lines.length * lineH + 20;
    // 黑条至少 72px 高，保证 96px 缩略图上仍能看到水印条
    final safeBarH = barH < 72 ? 72 : barH;
    final barTop = (decoded.height - safeBarH).clamp(0, decoded.height);

    // 半透明黑条（image 4.x：fillRect(Image, color:, ...)）
    img.fillRect(decoded,
        x1: 0, y1: barTop, x2: decoded.width - 1, y2: decoded.height - 1,
        color: img.ColorRgba8(0, 0, 0, 160));

    var y = barTop + 10;
    for (final text in lines) {
      img.drawString(decoded, text, font: font, x: 12, y: y,
          color: img.ColorRgba8(255, 255, 255, 255));
      y += lineH;
    }
    return Uint8List.fromList(img.encodePng(decoded));
  }

  /// yyyy-MM-dd HH:mm（本地时间）
  String _formatTime(DateTime t) {
    final mm = t.month.toString().padLeft(2, '0');
    final dd = t.day.toString().padLeft(2, '0');
    final hh = t.hour.toString().padLeft(2, '0');
    final mi = t.minute.toString().padLeft(2, '0');
    return '${t.year}-$mm-$dd $hh:$mi';
  }
}

/// 水印读数行构造（W/E 标签规避位图字体无中文的限制）。
///
/// [kind] 'w' 水表 / 'e' 电表；[reading] 表读数；[unit] m3 / kWh。
String buildReadingLine(String kind, double reading, String unit) {
  final label = kind == 'w' ? 'W' : 'E';
  final safeUnit = unit.replaceAll('³', '3'); // 位图字体无上标 ³
  final text = reading % 1 == 0
      ? reading.toStringAsFixed(0)
      : reading.toStringAsFixed(1);
  return '$label $text $safeUnit';
}
