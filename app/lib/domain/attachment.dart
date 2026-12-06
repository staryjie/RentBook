/// 合同附件纯逻辑 —— 文件名/类型映射/是否可在应用内预览（F-05）。
///
/// 与 UI 解耦，便于单测；隐私：不记录、不外传任何路径。
library;

/// 从路径里取显示用文件名（兼容 Windows/Unix 分隔符）
String attachmentFileName(String path) {
  final parts = path.split(RegExp(r'[\\/]')).where((s) => s.isNotEmpty).toList();
  return parts.isEmpty ? '附件' : parts.last;
}

/// 按扩展名推断 MIME（与选取附件时保持一致）
String attachmentMimeType(String? extension) {
  switch (extension?.toLowerCase()) {
    case 'pdf':
      return 'application/pdf';
    case 'jpg':
    case 'jpeg':
      return 'image/jpeg';
    case 'png':
      return 'image/png';
    case 'gif':
      return 'image/gif';
    case 'webp':
      return 'image/webp';
    case 'doc':
      return 'application/msword';
    case 'docx':
      return 'application/vnd.openxmlformats-officedocument.wordprocessingml.document';
    case 'xls':
      return 'application/vnd.ms-excel';
    case 'xlsx':
      return 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet';
    case 'txt':
      return 'text/plain';
    default:
      return 'application/octet-stream';
  }
}

/// 图片可在应用内预览；PDF/Office 等走系统分享「导出原件」
bool isPreviewableImage(String mimeType) => mimeType.startsWith('image/');
