/// 合同附件纯逻辑 —— 文件名/类型映射/文件头探测/是否可在应用内预览（F-05）。
///
/// 与 UI 解耦，便于单测；隐私：不记录、不外传任何路径。
library;

const String _mimePdf = 'application/pdf';
const String _mimeJpeg = 'image/jpeg';
const String _mimePng = 'image/png';
const String _mimeGif = 'image/gif';
const String _mimeWebp = 'image/webp';
const String _mimeBmp = 'image/bmp';
const String _mimeDoc = 'application/msword';
const String _mimeDocx =
    'application/vnd.openxmlformats-officedocument.wordprocessingml.document';
const String _mimeXls = 'application/vnd.ms-excel';
const String _mimeXlsx =
    'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet';
const String _mimeTxt = 'text/plain';
const String _mimeZip = 'application/zip';
const String _mimeOctet = 'application/octet-stream';

/// 从路径里取显示用文件名（兼容 Windows/Unix 分隔符）
String attachmentFileName(String path) {
  final parts = path.split(RegExp(r'[\\/]')).where((s) => s.isNotEmpty).toList();
  return parts.isEmpty ? '附件' : parts.last;
}

/// 按扩展名推断 MIME（与选取附件时保持一致）
String attachmentMimeType(String? extension) {
  switch (extension?.toLowerCase()) {
    case 'pdf':
      return _mimePdf;
    case 'jpg':
    case 'jpeg':
      return _mimeJpeg;
    case 'png':
      return _mimePng;
    case 'gif':
      return _mimeGif;
    case 'webp':
      return _mimeWebp;
    case 'doc':
      return _mimeDoc;
    case 'docx':
      return _mimeDocx;
    case 'xls':
      return _mimeXls;
    case 'xlsx':
      return _mimeXlsx;
    case 'txt':
      return _mimeTxt;
    default:
      return _mimeOctet;
  }
}

bool _startsWith(List<int> bytes, List<int> signature) {
  if (bytes.length < signature.length) return false;
  for (var i = 0; i < signature.length; i++) {
    if (bytes[i] != signature[i]) return false;
  }
  return true;
}

bool _asciiAt(List<int> bytes, int offset, String text) {
  if (bytes.length < offset + text.length) return false;
  for (var i = 0; i < text.length; i++) {
    if (bytes[offset + i] != text.codeUnitAt(i)) return false;
  }
  return true;
}

/// 按文件头（魔数）推断 MIME，扩展名仅作无法判定时的兜底。
///
/// 读取前 16 字节即可覆盖下表；Office 的 docx/xlsx 同为 ZIP 容器，
/// 无法仅凭魔数区分，故在 ZIP 容器下用扩展名做二次判别（不可信时退化到 application/zip）。
/// 这样扩展名伪造（如把 exe 改名 pdf）不会误导应用内预览判断。
///
/// | 魔数 | 类型 |
/// | --- | --- |
/// | `%PDF-` | application/pdf |
/// | `FF D8 FF` | image/jpeg |
/// | `89 50 4E 47 0D 0A 1A 0A` | image/png |
/// | `GIF8` | image/gif |
/// | `RIFF....WEBP` | image/webp |
/// | `BM` | image/bmp |
/// | `PK 03 04` | docx/xlsx（扩展名判别）或 application/zip |
/// | `D0 CF 11 E0 A1 B1 1A E1` | doc/xls（扩展名判别）或 octet-stream |
String attachmentMimeFromBytes(List<int> head, {String? extension}) {
  // 部分 PDF 在 %PDF- 前有 BOM 或空白，前 16 字节内搜索即可
  for (var i = 0; i + 5 <= head.length; i++) {
    if (_asciiAt(head, i, '%PDF-')) return _mimePdf;
  }
  if (head.length >= 3 && head[0] == 0xFF && head[1] == 0xD8 && head[2] == 0xFF) {
    return _mimeJpeg;
  }
  if (_startsWith(head, [0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A])) {
    return _mimePng;
  }
  if (_asciiAt(head, 0, 'GIF8')) return _mimeGif;
  if (_asciiAt(head, 0, 'RIFF') && _asciiAt(head, 8, 'WEBP')) return _mimeWebp;
  if (head.length >= 2 && head[0] == 0x42 && head[1] == 0x4D) return _mimeBmp;

  if (_startsWith(head, [0x50, 0x4B, 0x03, 0x04])) {
    switch (extension?.toLowerCase()) {
      case 'docx':
        return _mimeDocx;
      case 'xlsx':
        return _mimeXlsx;
      default:
        return _mimeZip;
    }
  }
  if (_startsWith(head, [
    0xD0, 0xCF, 0x11, 0xE0, 0xA1, 0xB1, 0x1A, 0xE1
  ])) {
    switch (extension?.toLowerCase()) {
      case 'doc':
        return _mimeDoc;
      case 'xls':
        return _mimeXls;
      default:
        return _mimeOctet;
    }
  }
  // 无魔数：可打印文本（含 UTF-8 中文，字节均 >= 0x20）才回退扩展名；
  // 出现控制字符（如 EXE 的 MZ\x90\x00）则拒绝按扩展名伪装。
  final looksLikeText = head.every((b) => b >= 0x20 || b == 0x09 || b == 0x0A || b == 0x0D);
  return looksLikeText ? attachmentMimeType(extension) : _mimeOctet;
}

/// 图片可在应用内预览；PDF/Office 等走系统分享「导出原件」
bool isPreviewableImage(String mimeType) => mimeType.startsWith('image/');
