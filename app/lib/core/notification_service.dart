import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter/services.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

import '../domain/reminder_engine.dart'
    show ReminderPlanItem, ReminderNotificationSink, reminderIdsForBill;

/// 通知服务：把提醒引擎的计划落到系统通知。
///
/// - iOS：UNUserNotificationCenter，pending 上限 64 条（引擎侧已限量）
/// - Android 12+：inexactAllowWhileIdle，避免申请 SCHEDULE_EXACT_ALARM 特殊权限
/// - 触发时刻统一本地 09:00（tz.local）
class NotificationService implements ReminderNotificationSink {
  NotificationService._();

  static final NotificationService instance = NotificationService._();

  final FlutterLocalNotificationsPlugin _plugin = FlutterLocalNotificationsPlugin();

  /// 打开系统通知设置页用的 MethodChannel（原生侧实现，避免引入 url_launcher 依赖）。
  static const MethodChannel _settingsChannel =
      MethodChannel('com.staryjie.rentbook/settings');

  bool _inited = false;

  /// 初始化插件（App 启动时调用一次）；插件只需初始化一次，但权限每次都重新查询。
  ///
  /// 关键修正：早期版本把「权限结果」缓存在 [_inited] 里——一旦首次拒绝，
  /// 后续任何 init() 都直接 return true，造成「开开关报成功却不显示」的假成功。
  /// 现在 [_inited] 只表示插件已 initialize，权限始终走 [requestPermission] 实时取。
  Future<bool> init() async {
    if (!_inited) {
      tz.initializeTimeZones();
      // iOS/Android 通用初始化；深链由 onDidReceiveNotificationResponse 回调处理
      const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
      const iosInit = DarwinInitializationSettings(
        requestAlertPermission: true,
        requestBadgePermission: true,
        requestSoundPermission: true,
      );
      await _plugin.initialize(
        const InitializationSettings(android: androidInit, iOS: iosInit),
        onDidReceiveNotificationResponse: _onTap,
      );
      _inited = true;
    }
    return await requestPermission();
  }

  /// 请求通知权限（iOS 弹窗 / Android 13+ 运行时权限）。
  Future<bool> requestPermission() async {
    // iOS
    final ios = _plugin.resolvePlatformSpecificImplementation<IOSFlutterLocalNotificationsPlugin>();
    if (ios != null) {
      final granted = await ios.requestPermissions(alert: true, badge: true, sound: true);
      return granted ?? false;
    }
    // Android 13+
    final android = _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
    if (android != null) {
      return await android.requestNotificationsPermission() ?? false;
    }
    return false;
  }

  /// 查询当前通知权限（只读取，不弹窗）。
  /// 供页面判断是否需要展示「去系统设置开启」引导卡。
  Future<bool> hasPermission() async {
    final ios = _plugin
        .resolvePlatformSpecificImplementation<IOSFlutterLocalNotificationsPlugin>();
    if (ios != null) {
      final settings = await ios.checkPermissions();
      // flutter_local_notifications 19.x 用 isEnabled/isAlertEnabled，旧版 alert 字段已移除。
      return settings?.isEnabled ?? false;
    }
    final android = _plugin
        .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
    if (android != null) {
      return await android.areNotificationsEnabled() ?? false;
    }
    return false;
  }

  /// 打开系统通知设置页（用户拒绝权限后引导跳转）。
  Future<void> openSystemSettings() async {
    // 插件 19.5.0 无 openNotificationSettings API，改走自建 MethodChannel。
    try {
      await _settingsChannel.invokeMethod<void>('openNotificationSettings');
    } on MissingPluginException {
      // 原生未实现时静默降级：用户仍可手动进系统设置开启。
    }
  }

  static void Function(String payload)? _onTapHandler;

  /// 冷启动时读取「用户点击通知打开 App」的深链 payload。
  ///
  /// flutter_local_notifications 在冷启动时不走 onDidReceiveNotificationResponse，
  /// 必须显式查 getNotificationAppLaunchDetails；否则点通知只能冷启动到首页。
  /// 需在 init() 之后调用（插件已初始化才能查询）。
  Future<String?> consumeLaunchPayload() async {
    final details = await _plugin.getNotificationAppLaunchDetails();
    if (details?.didNotificationLaunchApp != true) return null;
    final payload = details?.notificationResponse?.payload;
    if (payload == null || payload.isEmpty) return null;
    return payload;
  }

  /// 注册通知点击回调（深链跳转）
  static set onTapHandler(void Function(String payload)? handler) => _onTapHandler = handler;

  static Future<void> _onTap(NotificationResponse resp) async {
    final payload = resp.payload;
    if (payload != null && payload.isNotEmpty) {
      _onTapHandler?.call(payload);
    }
  }

  /// 清空本 App 全部 pending 通知（重排前的标准动作）
  @override
  Future<void> cancelAll() => _plugin.cancelAll();

  /// 精准取消某张账单的全部 pending 通知（id = billId*10 + 0..9，见 reminder_engine）。
  ///
  /// 标记已交后立即调用，阻止已排的逾期/提前通知继续送达；
  /// 比 cancelAll+全量重排更轻量，且不影响其他账单的提醒。
  Future<void> cancelForBill(int billId) async {
    for (final id in reminderIdsForBill(billId)) {
      await _plugin.cancel(id);
    }
  }

  /// 立即展示一条测试通知（验证权限与展示链路）
  Future<void> showTestNotification() async {
    const details = NotificationDetails(
      android: AndroidNotificationDetails(
        'rent-reminders',
        '交租提醒',
        channelDescription: '交租日多级提醒（提前 7/3/1 天、当天、逾期）',
        importance: Importance.high,
        priority: Priority.high,
      ),
      iOS: DarwinNotificationDetails(),
    );
    await _plugin.show(
      999999,
      '交租提醒 · 测试',
      '这是一条测试通知。提醒将在交租日 09:00 准时到达。',
      details,
      payload: '/bills',
    );
  }

  /// 按提醒计划逐条排入系统通知
  @override
  Future<void> scheduleAll(List<ReminderPlanItem> plan, {String? amountBody}) async {
    const details = NotificationDetails(
      android: AndroidNotificationDetails(
        'rent-reminders', // channel id
        '交租提醒', // channel name
        channelDescription: '交租日多级提醒（提前 7/3/1 天、当天、逾期）',
        importance: Importance.high,
        priority: Priority.high,
      ),
      iOS: DarwinNotificationDetails(),
    );
    for (final item in plan) {
      // 单条排期失败不能拖垮整批：flutter_local_notifications 在传入时刻
      // 已 <= 当前时刻时会抛 ArgumentError（临界秒：plan 生成后到 scheduleAll
      // 之间过了几百毫秒），若不加容错，后面的通知就全部排不上。
      try {
        final tzTime = tz.TZDateTime.from(item.scheduled, tz.local);
        await _plugin.zonedSchedule(
          item.id,
          item.title,
          item.body,
          tzTime,
          details,
          payload: item.payload,
          // Android 12+ 允许非精确触发（免 SCHEDULE_EXACT_ALARM 权限）
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        );
      } catch (_) {
        // 跳过这一条，继续排后面的通知（离线可用 / 不让一条坏数据毁掉全部提醒）
        continue;
      }
    }
  }
}
