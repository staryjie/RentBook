/// RentBook drift 数据库 —— 11 表 + app_settings KV（DESIGN.md §2.2）
///
/// 约定：
/// * 金额一律整型「分」；读数 ×10 存整（允许 1 位小数）
/// * 所有表带 created_at；业务数据不硬删（deleted_at 软删由上层约定）
/// * drift 生成文件 *.g.dart 入库（团队共享 schema）
/// * drift 不支持 `--` 注释，头部说明用 doc comment 承载
library;

import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../domain/contract.dart' as domain;
import '../domain/period_mode.dart' show PeriodMode;

part 'app_database.g.dart';

// ============ 1. 合同 ============
@DataClassName('ContractRow')
class Contracts extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get title => text().withLength(min: 1, max: 60)();
  TextColumn get address => text().nullable()();
  IntColumn get monthlyRentCents => integer()(); // 月租金（分）
  DateTimeColumn get startDate => dateTime()(); // 租期开始
  DateTimeColumn get endDate => dateTime()(); // 租期结束
  // 交租日 1~28；月末特殊值 31 表示当月最后一天（下期生效版本化见 payment_day_history）
  IntColumn get paymentDay => integer().withDefault(const Constant(15))();
  // 账期口径：anniversary=起租日推算（交租日=起租日前一天）/ calendar=自然月折算
  // 存量合同默认 anniversary；仅影响新账期，已有账单不重算
  TextColumn get periodMode => textEnum<PeriodMode>()
      .withDefault(const Constant('anniversary'))();
  // 租房方式：shared=合租（有室友分摊）/ whole=整租（无分摊）
  TextColumn get rentMode =>
      textEnum<RentMode>().withDefault(const Constant('shared'))();
  IntColumn get depositCents => integer().withDefault(const Constant(0))(); // 押金（分）
  // 押金缴纳日期（原型 sh-deposit「缴纳日期」）
  DateTimeColumn get depositPaidDate => dateTime().nullable()();
  // 押金状态（M5）：none=未收 / held=已收 / partial=部分退还 / returned=全额已退 / disputed=纠纷
  // 默认值 held（存量合同押金都已收；新建时 UI 显式传 none/held）
  TextColumn get depositStatus =>
      textEnum<DepositStatus>().withDefault(const Constant('held'))();
  IntColumn get depositReturnedCents =>
      integer().nullable()(); // 已退还金额（分）
  TextColumn get depositNote => text().nullable()(); // 押金备注（扣款说明等）
  TextColumn get status => textEnum<ContractDbStatus>()(); // active/ended
  TextColumn get note => text().nullable()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
}

/// 租房方式（shared 合租 / whole 整租）
enum RentMode { shared, whole }

/// 交租日变更历史（版本化：下期生效，历史账单不变）
class PaymentDayHistory extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get contractId => integer().references(Contracts, #id)();
  IntColumn get paymentDay => integer()(); // 1~28 或 31=月末
  DateTimeColumn get effectiveFrom => dateTime()(); // 生效账期起点日
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
}

enum DepositStatus { none, held, partial, returned, disputed }

enum ContractDbStatus { active, ended }

// ============ 2. 价格史（调价不回溯，按账期起点日匹配） ============
class PriceHistory extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get contractId => integer().references(Contracts, #id)();
  IntColumn get monthlyRentCents => integer()();
  RealColumn get waterUnitPrice => real()(); // 元/m³
  RealColumn get elecUnitPrice => real()(); // 元/kWh
  DateTimeColumn get effectiveFrom => dateTime()(); // 生效账期起点日
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
}

// ============ 3. 固定费用项（可选，有才启用） ============
class FixedFees extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get contractId => integer().references(Contracts, #id)();
  TextColumn get name => text()(); // 清洁费/物业费/网费/自定义
  IntColumn get amountCents => integer()();
  BoolColumn get active => boolean().withDefault(const Constant(true))(); // 启用才计费
  DateTimeColumn get effectiveFrom => dateTime()(); // 自该账期起生效
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
}

// ============ 4. 室友 ============
class Roommates extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get contractId => integer().references(Contracts, #id)();
  TextColumn get name => text().withLength(min: 1, max: 30)();
  TextColumn get note => text().nullable()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
}

// ============ 5. 分摊规则（每室友水/电独立配置） ============
class SplitRules extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get contractId => integer().references(Contracts, #id)();
  IntColumn get roommateId => integer().references(Roommates, #id)();
  TextColumn get kind => textEnum<SplitKind>()(); // water/electricity
  TextColumn get mode => textEnum<SplitMode>()(); // perHead/ratio/fixed
  RealColumn get ratio => real().nullable()(); // 固定比例 0~1
  IntColumn get fixedCents => integer().nullable()(); // 固定金额（分）
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
}

enum SplitKind { water, electricity }

enum SplitMode { perHead, ratio, fixed }

// ============ 6. 抄表事件（换表走 meter_events，见 DESIGN.md 规则 7） ============
class MeterEvents extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get contractId => integer().references(Contracts, #id)();
  TextColumn get kind => textEnum<MeterKind>()(); // water/electricity
  RealColumn get reading => real()(); // 本期读数
  RealColumn get previousReading => real()(); // 上期读数
  RealColumn get newMeterBase => real().nullable()(); // 换表时新表底数
  DateTimeColumn get readingDate => dateTime()(); // 抄表日
  BoolColumn get isEstimate => boolean().withDefault(const Constant(false))(); // F-10/F-11 估读标记
  TextColumn get photoPath => text().nullable()(); // 主照片（含水印）
  TextColumn get note => text().nullable()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
}

enum MeterKind { water, electricity }

// ============ 7. 读数照片（水印参数快照，可多张） ============
class MeterPhotos extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get meterEventId => integer().references(MeterEvents, #id)();
  TextColumn get filePath => text()(); // 沙盒 Documents/photos/
  DateTimeColumn get takenAt => dateTime()(); // 拍摄时间/无则录入时间
  TextColumn get watermarkJson => text().nullable()(); // 时间/读数/位置开关快照
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
}

// ============ 8. 账期 ============
class BillingPeriods extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get contractId => integer().references(Contracts, #id)();
  DateTimeColumn get periodStart => dateTime()(); // 上一交租日+1天 00:00
  DateTimeColumn get periodEnd => dateTime()(); // 本交租日 24:00
  DateTimeColumn get dueDate => dateTime()(); // 交租日
  BoolColumn get generated => boolean().withDefault(const Constant(false))(); // 已生成账单
  BoolColumn get isPartial => boolean().withDefault(const Constant(false))(); // F-15 非整月标志
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
}

// ============ 9. 账单 ============
class Bills extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get contractId => integer().references(Contracts, #id)();
  IntColumn get periodId => integer().references(BillingPeriods, #id)();
  IntColumn get rentCents => integer()(); // 基本房租（按 price_history 匹配）
  IntColumn get waterCents => integer().withDefault(const Constant(0))();
  IntColumn get elecCents => integer().withDefault(const Constant(0))();
  IntColumn get fixedCents => integer().withDefault(const Constant(0))(); // 已启用固定项合计
  IntColumn get adjustCents => integer().withDefault(const Constant(0))(); // 手动调整（减免- 补收+）
  IntColumn get totalCents => integer()(); // 合计
  IntColumn get paidAmountCents => integer().nullable()(); // F-16 实付金额（null=未记录）
  TextColumn get status => textEnum<BillDbStatus>()(); // upcoming/pending/paid/overdue
  TextColumn get payMethod => text().nullable()(); // 支付方式
  TextColumn get proofPath => text().nullable()(); // 转账/打款截图（可选）
  TextColumn get note => text().nullable()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get paidAt => dateTime().nullable()();
}

enum BillDbStatus { upcoming, pending, paid, overdue }

// ============ 10. 分摊结果快照（规则变更不回溯历史账单） ============
class BillSplits extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get billId => integer().references(Bills, #id)();
  IntColumn get roommateId => integer().references(Roommates, #id)();
  TextColumn get kind => textEnum<SplitKind>()(); // water/electricity
  IntColumn get amountCents => integer()(); // 该室友该项应付
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
}

// ============ 11. 附件（合同图片/PDF 存档） ============
class Attachments extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get contractId => integer().references(Contracts, #id)();
  TextColumn get filePath => text()();
  TextColumn get mimeType => text()(); // image/* | application/pdf
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
}

// ============ 12. KV 设置（提醒时间/异常阈值等） ============
class AppSettings extends Table {
  TextColumn get key => text()();
  TextColumn get value => text()();

  @override
  Set<Column> get primaryKey => {key};
}

@DriftDatabase(
  tables: [
    Contracts,
    PaymentDayHistory,
    PriceHistory,
    FixedFees,
    Roommates,
    SplitRules,
    MeterEvents,
    MeterPhotos,
    BillingPeriods,
    Bills,
    BillSplits,
    Attachments,
    AppSettings,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase() : super(_open());

  /// 测试用：内存数据库（注入 QueryExecutor）
  AppDatabase.forTesting(super.e);

  @override
  int get schemaVersion => 5;

  // ============ 合同 CRUD ============
  //
  // drift 行类型为 ContractRow（@DataClassName），领域实体为 domain.Contract。

  /// 全部合同，进行中在前、创建时间倒序
  Stream<List<domain.Contract>> watchContracts() {
    return (select(contracts)
          ..orderBy([
            (t) => OrderingTerm(
                  expression: t.status,
                  mode: OrderingMode.asc,
                ),
            (t) => OrderingTerm(
                  expression: t.createdAt,
                  mode: OrderingMode.desc,
                ),
          ]))
        .watch()
        .map((rows) => rows.map(_rowToContract).toList());
  }

  /// 按 id 查单个合同
  Future<domain.Contract?> getContract(int id) async {
    final query = select(contracts)..where((t) => t.id.equals(id));
    final row = await query.getSingleOrNull();
    return row == null ? null : _rowToContract(row);
  }

  /// 新建合同，返回主键
  Future<int> createContract(ContractsCompanion entry) =>
      into(contracts).insert(entry);

  /// 更新合同（Companion 局部更新）
  Future<bool> updateContract(ContractsCompanion entry) =>
      (update(contracts)..where((t) => t.id.equals(entry.id.value)))
          .write(entry)
          .then((rows) => rows > 0);

  /// 结束合同（软状态，不物理删除历史账单）
  Future<int> endContract(int id) => (update(contracts)..where((t) => t.id.equals(id)))
      .write(const ContractsCompanion(status: Value(ContractDbStatus.ended)));

  /// drift 行 → 领域实体
  domain.Contract _rowToContract(ContractRow row) => domain.Contract(
        id: row.id,
        title: row.title,
        address: row.address ?? '',
        monthlyRentCents: row.monthlyRentCents,
        startDate: row.startDate,
        endDate: row.endDate,
        paymentDay: row.paymentDay,
        periodMode: row.periodMode,
        rentMode: row.rentMode,
        depositPaidDate: row.depositPaidDate,
        depositCents: row.depositCents,
        depositStatus: row.depositStatus,
        depositReturnedCents: row.depositReturnedCents,
        depositNote: row.depositNote,
        status: row.status == ContractDbStatus.active
            ? domain.ContractStatus.active
            : domain.ContractStatus.ended,
        note: row.note,
      );

  @override
  MigrationStrategy get migration => MigrationStrategy(
        // SQLite 默认关闭外键约束（PRAGMA foreign_keys=OFF），表定义里的
        // REFERENCES 形同虚设。每次连接打开时显式开启，让 13 张表的父子关系
        // 真正生效，杜绝 contractId=0 之类的孤儿行再次写入。
        beforeOpen: (details) async {
          await customStatement('PRAGMA foreign_keys = ON');
        },
        onUpgrade: (m, from, to) async {
          // v1 → v2：押金状态/退还金额/备注（M5 押金管理）
          if (from < 2) {
            await m.addColumn(contracts, contracts.depositStatus);
            await m.addColumn(contracts, contracts.depositReturnedCents);
            await m.addColumn(contracts, contracts.depositNote);
          }
          // v2 → v3：租房方式 / 押金缴纳日期 / 交租日变更历史
          if (from < 3) {
            await m.addColumn(contracts, contracts.rentMode);
            await m.addColumn(contracts, contracts.depositPaidDate);
            await m.createTable(paymentDayHistory);
          }
          // v3 → v4：估读标记 / 非整月标志 / 实付金额
          if (from < 4) {
            await m.addColumn(meterEvents, meterEvents.isEstimate);
            await m.addColumn(billingPeriods, billingPeriods.isPartial);
            await m.addColumn(bills, bills.paidAmountCents);
          }
          // v4 → v5：账期口径（存量合同沿用默认 anniversary，历史账单不动）
          if (from < 5) {
            await m.addColumn(contracts, contracts.periodMode);
          }
        },
      );
}

LazyDatabase _open() {
  return LazyDatabase(() async {
    final dir = await getApplicationDocumentsDirectory();
    await Directory('${dir.path}/photos').create(recursive: true);
    final file = File(p.join(dir.path, 'rentbook.sqlite3'));
    return NativeDatabase.createInBackground(file);
  });
}
