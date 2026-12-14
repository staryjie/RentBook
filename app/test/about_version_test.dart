// F44 回归：关于页版本行必须显示 buildVersionLabel（防止改回硬编码 0.1.0）。
// 与 navigation_fix_test 同款脚手架：内存 DB + 具名 router host。
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:rentbook/core/build_info.dart';
import 'package:rentbook/core/router.dart';
import 'package:rentbook/data/app_database.dart';
import 'package:rentbook/providers/providers.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late AppDatabase db;

  setUp(() => db = AppDatabase.forTesting(NativeDatabase.memory()));
  tearDown(() async => db.close());

  testWidgets('关于页显示 buildVersionLabel，不是硬编码旧版本号', (tester) async {
    final router = buildRouter();
    await tester.pumpWidget(ProviderScope(
      overrides: [
        appDatabaseProvider.overrideWithValue(db),
        themeModeProvider.overrideWith(_TestThemeModeNotifier.new),
      ],
      child: MaterialApp.router(routerConfig: router),
    ));
    await tester.pumpAndSettle();

    router.go('/me');
    await tester.pumpAndSettle();

    // 版本行在「通用」分组底部，需滚动出视口
    final label = find.text(buildVersionLabel, skipOffstage: false);
    await tester.scrollUntilVisible(label, 300,
        scrollable: find.byType(Scrollable).first);
    await tester.pumpAndSettle();

    expect(find.text(buildVersionLabel), findsOneWidget);
    expect(find.text('RentBook 0.1.0'), findsNothing);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();
  });
}

/// 测试用主题 notifier：不读写 SharedPreferences，避免插件缺失异常。
class _TestThemeModeNotifier extends ThemeModeNotifier {
  @override
  ThemeMode build() => ThemeMode.system;
}
