// 导航回归：验证 router 在 Provider 中缓存为同一实例，防 rebuild 重建导航栈。
// （用户反馈：编辑合同页无返回/右滑退出、切外观跳首页，根因均为 build() 内重建 router）
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rentbook/core/router.dart';

void main() {
  test('appRouterProvider 缓存同一实例（防 rebuild 重建导航栈）', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    final r1 = container.read(appRouterProvider);
    final r2 = container.read(appRouterProvider);
    expect(identical(r1, r2), isTrue);
  });
}
