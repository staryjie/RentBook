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

  group('attachmentMimeFromBytes（文件头探测）', () {
    List<int> ascii(String s) => s.codeUnits;

    test('常见魔数：PDF/JPEG/PNG/GIF/WebP/BMP', () {
      expect(attachmentMimeFromBytes(ascii('%PDF-1.7')), 'application/pdf');
      expect(attachmentMimeFromBytes([0xFF, 0xD8, 0xFF, 0xE0]), 'image/jpeg');
      expect(attachmentMimeFromBytes([
        0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A
      ]), 'image/png');
      expect(attachmentMimeFromBytes(ascii('GIF89a')), 'image/gif');
      expect(
          attachmentMimeFromBytes([
            ...ascii('RIFF'), 0, 0, 0, 0, ...ascii('WEBP')
          ]),
          'image/webp');
      expect(attachmentMimeFromBytes([0x42, 0x4D, 0x00]), 'image/bmp');
    });

    test('扩展名伪装不会误导预览：exe 改名 pdf 仍按魔数判 octet-stream', () {
      expect(
          attachmentMimeFromBytes(ascii('MZ\x90\x00'), extension: 'pdf'),
          'application/octet-stream');
      expect(
          attachmentMimeFromBytes([0xFF, 0xD8, 0xFF], extension: 'pdf'),
          'image/jpeg');
    });

    test('ZIP 容器（docx/xlsx）用扩展名二次判别，未知退化为 application/zip', () {
      final zipHead = [0x50, 0x4B, 0x03, 0x04];
      expect(
          attachmentMimeFromBytes(zipHead, extension: 'DOCX'),
          'application/vnd.openxmlformats-officedocument.wordprocessingml.document');
      expect(
          attachmentMimeFromBytes(zipHead, extension: 'xlsx'),
          'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet');
      expect(attachmentMimeFromBytes(zipHead, extension: 'pdf'),
          'application/zip');
    });

    test('OLE2 容器（doc/xls）同理，未知退化为 octet-stream', () {
      final oleHead = [0xD0, 0xCF, 0x11, 0xE0, 0xA1, 0xB1, 0x1A, 0xE1];
      expect(attachmentMimeFromBytes(oleHead, extension: 'doc'),
          'application/msword');
      expect(
          attachmentMimeFromBytes(oleHead, extension: 'xls'),
          'application/vnd.ms-excel');
      expect(attachmentMimeFromBytes(oleHead), 'application/octet-stream');
    });

    test('无魔数（纯文本/空文件）回退扩展名', () {
      expect(attachmentMimeFromBytes(ascii('租金收据'), extension: 'txt'),
          'text/plain');
      expect(attachmentMimeFromBytes(const [], extension: 'png'), 'image/png');
    });
  });

  group('isPreviewableImage', () {
    test('只有图片走应用内预览，PDF/Office 走导出原件', () {
      expect(isPreviewableImage('image/jpeg'), isTrue);
      expect(isPreviewableImage('application/pdf'), isFalse);
    });
  });
}
