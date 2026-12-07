/// 领域实体 —— 合同（纯 Dart，不依赖 Flutter/SQLite）
///
/// 一份租房合同是本 App 的根聚合：价格、固定项、室友、账期都挂在合同下。
/// 金额以「分」为单位的整数存储，避免浮点误差；UI 层负责格式化。
library;

import '../../data/app_database.dart' show DepositStatus, RentMode;
import 'period_mode.dart' show PeriodMode;

/// 交租日候选：1~28 任意一天 + 月末（31）。
/// 29/30 不单列，避免让用户在「固定日/月末」之间产生歧义（FEATURES.md F-07）。
const List<int> paymentDayOptions = <int>[
  1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14,
  15, 16, 17, 18, 19, 20, 21, 22, 23, 24, 25, 26, 27, 28,
  31,
];

class Contract {
  const Contract({
    required this.id,
    required this.title,
    required this.address,
    required this.monthlyRentCents,
    required this.startDate,
    required this.endDate,
    required this.paymentDay,
    this.periodMode = PeriodMode.anniversary,
    this.rentMode = RentMode.shared,
    this.depositPaidDate,
    required this.depositCents,
    this.depositStatus = DepositStatus.held,
    this.depositReturnedCents,
    this.depositNote,
    required this.status,
    this.note,
  });

  /// 数据库主键（自增；草稿态为空由调用方决定）
  final int? id;

  /// 合同名称，如「XX公寓 8 楼 801」
  final String title;

  /// 合同地址
  final String address;

  /// 月租金（分）
  final int monthlyRentCents;

  /// 租期开始日
  final DateTime startDate;

  /// 租期结束日
  final DateTime endDate;

  /// 交租日（1~28；月末特殊值 31 表示当月最后一天）
  final int paymentDay;

  /// 账期口径：anniversary 起租日推算 / calendar 自然月折算
  final PeriodMode periodMode;

  /// 租房方式（shared 合租需分摊 / whole 整租不生成分摊）
  final RentMode rentMode;

  /// 押金缴纳日期（可选，原型 sh-deposit）
  final DateTime? depositPaidDate;

  /// 押金（分）
  final int depositCents;

  /// 押金状态（M5：none 未收 / held 已收 / partial 部分退还 / returned 全额已退 / disputed 纠纷）
  final DepositStatus depositStatus;

  /// 已退还押金（分）
  final int? depositReturnedCents;

  /// 押金备注（扣款说明等）
  final String? depositNote;

  /// 合同状态
  final ContractStatus status;

  /// 备注
  final String? note;

  Contract copyWith({
    int? id,
    String? title,
    String? address,
    int? monthlyRentCents,
    DateTime? startDate,
    DateTime? endDate,
    int? paymentDay,
    PeriodMode? periodMode,
    RentMode? rentMode,
    DateTime? depositPaidDate,
    bool clearDepositPaidDate = false,
    int? depositCents,
    DepositStatus? depositStatus,
    int? depositReturnedCents,
    String? depositNote,
    bool clearDepositReturned = false,
    bool clearDepositNote = false,
    ContractStatus? status,
    String? note,
  }) =>
      Contract(
        id: id ?? this.id,
        title: title ?? this.title,
        address: address ?? this.address,
        monthlyRentCents: monthlyRentCents ?? this.monthlyRentCents,
        startDate: startDate ?? this.startDate,
        endDate: endDate ?? this.endDate,
        paymentDay: paymentDay ?? this.paymentDay,
        periodMode: periodMode ?? this.periodMode,
        rentMode: rentMode ?? this.rentMode,
        depositPaidDate:
            clearDepositPaidDate ? null : (depositPaidDate ?? this.depositPaidDate),
        depositCents: depositCents ?? this.depositCents,
        depositStatus: depositStatus ?? this.depositStatus,
        depositReturnedCents:
            clearDepositReturned ? null : (depositReturnedCents ?? this.depositReturnedCents),
        depositNote: clearDepositNote ? null : (depositNote ?? this.depositNote),
        status: status ?? this.status,
        note: note ?? this.note,
      );

  /// 剩余租期天数（到期日 - 今天，负数表示已过期）
  int daysUntilEnd(DateTime now) => endDate.difference(now).inDays;

  /// 距下一个交租日的天数与日期（用于首页倒计时条）
  (DateTime, int) nextPaymentDate(DateTime now) {
    final today = DateTime(now.year, now.month, now.day);
    DateTime clamped(int year, int month) {
      final last = DateTime(year, month + 1, 0).day;
      return DateTime(year, month, paymentDay > last ? last : paymentDay);
    }

    var candidate = clamped(now.year, now.month);
    if (candidate.isBefore(today)) {
      candidate = now.month == 12
          ? clamped(now.year + 1, 1)
          : clamped(now.year, now.month + 1);
    }
    return (candidate, candidate.difference(today).inDays);
  }
}

/// 合同状态机：进行中 → 即将到期/已结束（历史合同冻结只读）
enum ContractStatus {
  /// 进行中（同一时间仅一份，FEATURES.md 业务规则 4）
  active,

  /// 已结束（冻结只读，可归档查看）
  ended,
}

/// 状态的中文展示名
extension ContractStatusLabel on ContractStatus {
  String get label => switch (this) {
        ContractStatus.active => '进行中',
        ContractStatus.ended => '已结束',
      };
}

/// 押金状态的中文展示名
extension DepositStatusLabel on DepositStatus {
  String get label => switch (this) {
        DepositStatus.none => '未收取',
        DepositStatus.held => '已收取',
        DepositStatus.partial => '部分退还',
        DepositStatus.returned => '全额已退',
        DepositStatus.disputed => '纠纷中',
      };
}
