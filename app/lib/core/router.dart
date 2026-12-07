/// 路由 —— 底部 4 Tab（首页/账单/统计/我的）+ 合同与账单次级页（M2）
///
/// 与原型（rent_app_prototype.html）导航结构一致：
/// /                Shell（StatefulShellRoute 4 分支）
/// /contracts/new   合同编辑分步表单
/// /contracts/:id   合同详情
/// /bills/:id       账单详情
/// /bills/:id/meter 录读数（参数为合同 id，从账单详情/首页跳入）
/// /contracts/:id/meter-replace 换表登记（参数为合同 id，从合同详情跳入）
/// /remind          提醒设置（原型 s-remind）
/// /contracts/:id/roommates 室友与分摊规则（原型 s-roommates）
library;

import 'package:go_router/go_router.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../ui/home/home_page.dart';
import '../ui/bills/bills_page.dart';
import '../ui/bills/bill_detail_page.dart';
import '../ui/bills/meter_entry_page.dart';
import '../ui/bills/meter_replace_page.dart';
import '../ui/stats/stats_page.dart';
import '../ui/me/me_page.dart';
import '../ui/me/remind_page.dart';
import '../ui/contract/contract_edit_page.dart';
import '../ui/contract/contract_detail_page.dart';
import '../ui/contract/roommates_page.dart';
import '../ui/import/import_page.dart';
import '../ui/home_shell.dart';

/// 全局唯一 router 实例（缓存在 Provider 中，不在 build() 里重建）。
///
/// 关键教训：若在 RentBookApp.build() 里直接 `final router = buildRouter()`，
/// 任何 rebuild（主题切换、provider 状态变化）都会生成新 router 实例，
/// 导航栈被丢弃 → 编辑合同页无返回按钮、右滑退出 App、切外观跳回首页。
/// 用 Provider 缓存后，深链 handler 与 MaterialApp.router 共用同一实例。
final Provider<GoRouter> appRouterProvider = Provider<GoRouter>((ref) => buildRouter());

/// 全局路由配置（navigatorKey 由 MaterialApp.router 提供）
///
/// 录读数页挂在根级（不带 Tab 栏）：该页是全屏操作页（输入+拍照+保存），
/// 内容超长时底部 Tab 栏会把保存按钮裁剪成不可点（真机回归发现的缺陷），
/// 改为根级全屏路由后由 AppBar 返回键回到账单详情。
/// 注意：ImportPage 子页用 Navigator.pushNamed('/import/csv')——go_router
/// 的 pushNamed 走同名路由匹配，因此 /import* 必须挂在根级 routes 下。
GoRouter buildRouter() => GoRouter(
      initialLocation: '/home',
      routes: [
        StatefulShellRoute.indexedStack(
          builder: (context, state, shell) =>
              HomeShell(shell: shell),
          branches: [
            StatefulShellBranch(routes: [
              GoRoute(path: '/home', builder: (_, __) => const HomePage()),
            ]),
            StatefulShellBranch(routes: [
              GoRoute(path: '/bills', builder: (_, __) => const BillsPage()),
              GoRoute(
                path: '/bills/:id',
                builder: (_, state) => BillDetailPage(
                  billId: int.parse(state.pathParameters['id']!),
                ),
              ),
            ]),
            StatefulShellBranch(routes: [
              GoRoute(path: '/stats', builder: (_, __) => const StatsPage()),
            ]),
            StatefulShellBranch(routes: [
              GoRoute(path: '/me', builder: (_, __) => const MePage()),
            ]),
          ],
        ),
        GoRoute(
          path: '/bills/meter/:contractId',
          builder: (_, state) => MeterEntryPage(
            contractId: int.parse(state.pathParameters['contractId']!),
          ),
        ),
        GoRoute(
          path: '/contracts/new',
          builder: (_, __) => const ContractEditPage(),
        ),
        GoRoute(
          path: '/contracts/:id/edit',
          builder: (_, state) => ContractEditPage(
            contractId: int.parse(state.pathParameters['id']!),
          ),
        ),
        GoRoute(
          path: '/contracts/:id/meter-replace',
          builder: (_, state) => MeterReplacePage(
            contractId: int.parse(state.pathParameters['id']!),
          ),
        ),
        GoRoute(
          path: '/contracts/:id/roommates',
          builder: (_, state) => RoommatesPage(
            contractId: int.parse(state.pathParameters['id']!),
          ),
        ),
        GoRoute(
          path: '/contracts/:id',
          builder: (_, state) => ContractDetailPage(
            id: int.parse(state.pathParameters['id']!),
          ),
        ),
        // 提醒设置：从「我的」进入，全屏不带 Tab 栏（原型 s-remind）
        GoRoute(path: '/remind', builder: (_, __) => const RemindPage()),
        // M7 历史账单导入：分流首屏 / CSV 向导 / 手动补录（全屏不带 Tab 栏，同录读数模式）
        GoRoute(path: '/import', builder: (_, __) => const ImportPage()),
        GoRoute(path: '/import/csv', builder: (_, __) => const CsvImportPage()),
        GoRoute(
          path: '/import/manual',
          builder: (_, __) => const ManualEntryPage(),
        ),
      ],
    );
