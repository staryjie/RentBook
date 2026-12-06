/// 领域实体 —— 合同（纯 Dart，不依赖 Flutter/SQLite）
///
/// 一份租房合同是本 App 的根聚合：价格、固定项、室友、账期都挂在合同下。
/// 金额以「分」为单位的整数存储，避免浮点误差；UI 层负责格式化。
library;

import '../../data/app_database.dart' show DepositStatus, RentMode;

class Contract {
  const Contract({
    required this.id,
    required this.title,
    required this.address,
    required this.monthlyRentCents,
    required this.startDate,
    required this.endDate,
    required this.paymentDay,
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
    var candidate = DateTime(now.year, now.month, paymentDay);
    if (candidate.isBefore(DateTime(now.year, now.month, now.day))) {
      candidate = DateTime(now.year, now.month + 1, paymentDay);
    }
    return (
      candidate,
      candidate.difference(DateTime(now.year, now.month, now.day)).inDays,
    );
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
