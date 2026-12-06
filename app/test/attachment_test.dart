/// 合同附件纯逻辑单测（F-05）
library;

import 'package:flutter_test/flutter_test.dart';

import 'package:rentbook/domain/attachment.dart';

void main() {
  group('attachmentFileName', () {
    test('兼容 Windows/Unix 路径', () {
      expect(attachmentFileName(r'C:\Users\me\合同.pdf'), '合同.pdf');
      expect(attachmentFileName('/tmp/扫描件.png'), '扫描件.png');
      expect(attachmentFileName(''), '附件');
    });
  });

  group('attachmentMimeType', () {
    test('常见扩展名映射与大小写不敏感', () {
      expect(attachmentMimeType('PDF'), 'application/pdf');
      expect(attachmentMimeType('JPG'), 'image/jpeg');
      expect(attachmentMimeType('png'), 'image/png');
      expect(attachmentMimeType(null), 'application/octet-stream');
    });
  });

  group('isPreviewableImage', () {
    test('只有图片走应用内预览，PDF/Office 走导出原件', () {
      expect(isPreviewableImage('image/jpeg'), isTrue);
      expect(isPreviewableImage('application/pdf'), isFalse);
    });
  });
}
