/// 路由 —— 底部 4 Tab（首页/账单/统计/我的）+ 合同与账单次级页（M2）
///
/// 与原型（rent_app_prototype.html）导航结构一致：
/// /                Shell（StatefulShellRoute 4 分支）
/// /contracts/new   合同编辑分步表单
/// /contracts/:id   合同详情
/// /bills/:id       账单详情
/// /bills/:id/meter 录读数（参数为合同 id，从账单详情/首页跳入）
library;

import 'package:go_router/go_router.dart';

import '../ui/home/home_page.dart';
import '../ui/bills/bills_page.dart';
import '../ui/bills/bill_detail_page.dart';
import '../ui/bills/meter_entry_page.dart';
import '../ui/stats/stats_page.dart';
import '../ui/me/me_page.dart';
import '../ui/contract/contract_edit_page.dart';
import '../ui/contract/contract_detail_page.dart';
import '../ui/home_shell.dart';

/// 全局路由配置（navigatorKey 由 MaterialApp.router 提供）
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
              GoRoute(
                path: '/bills/meter/:contractId',
                builder: (_, state) => MeterEntryPage(
                  contractId: int.parse(state.pathParameters['contractId']!),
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
          path: '/contracts/new',
          builder: (_, __) => const ContractEditPage(),
        ),
        GoRoute(
          path: '/contracts/:id',
          builder: (_, state) => ContractDetailPage(
            id: int.parse(state.pathParameters['id']!),
          ),
        ),
      ],
    );
