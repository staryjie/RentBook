/// 账期口径（新建合同时二选一）
///
/// * anniversary 起租日推算：起租日决定每期边界，交租日 = 边界前一天。
///   例：3.18 起租 → 第一期 3.18–4.17（4.17 交租），第二期 4.18–5.17。
///   paymentDay 在此口径下不参与推演（UI 仍保留该字段用于其它业务/历史兼容）。
/// * calendar 自然月折算：账期按自然月 1 号到月末划分，月中起租的首期与
///   被合同结束日截断的末期按自然日 ÷ 30 折算；交租日沿用 paymentDay。
library;

enum PeriodMode { anniversary, calendar }

extension PeriodModeLabel on PeriodMode {
  String get label => switch (this) {
        PeriodMode.anniversary => '起租日推算',
        PeriodMode.calendar => '自然月折算',
      };

  /// 表单里的补充说明（让用户明白两种口径对交租日的影响）
  String get hint => switch (this) {
        PeriodMode.anniversary => '每期从起租日推一个月，交租日=起租日前一天；不使用交租日设置',
        PeriodMode.calendar => '账期按自然月 1 日~月末，月中起租按天折算；交租日沿用下方设置',
      };
}
