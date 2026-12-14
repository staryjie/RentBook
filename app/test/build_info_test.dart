/// 构建信息单测（F44）：dart-define 未注入时的默认值可展示。
/// 构建脚本注入真实值时由脚本保证格式，这里只钉住默认值不为空/格式合理。
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:rentbook/core/build_info.dart';

void main() {
  test('buildVersionLabel 含版本与哈希占位，默认 dev 标明非正式包', () {
    expect(buildAppVersion, isNotEmpty);
    expect(buildCommitHash, isNotEmpty);
    expect(buildVersionLabel, contains('RentBook'));
    expect(buildVersionLabel, contains(buildAppVersion));
    expect(buildVersionLabel, contains(buildCommitHash));
    // 测试环境未注入 dart-define → 默认 dev
    expect(buildCommitHash, 'dev');
  });
}
