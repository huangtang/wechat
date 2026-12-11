import 'dart:io';

import 'package:flutter_local_notifications/flutter_local_notifications.dart';

/// Disguised notifications: never show chat content; only a fake update notice.
class NotifyService {
  NotifyService._();
  static final NotifyService instance = NotifyService._();

  static const _channelId = 'reader_update';
  static const _channelName = '版本更新';
  static const _notifyId = 10086;

  final FlutterLocalNotificationsPlugin _plugin = FlutterLocalNotificationsPlugin();
  bool _ready = false;
  bool _showing = false;

  bool get isShowing => _showing;

  Future<void> init({required void Function() onTapOpenReader}) async {
    if (_ready) return;
    const android = AndroidInitializationSettings('@mipmap/ic_launcher');
    const ios = DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: false,
      requestSoundPermission: false,
    );
    await _plugin.initialize(
      const InitializationSettings(android: android, iOS: ios),
      onDidReceiveNotificationResponse: (_) => onTapOpenReader(),
    );

    if (Platform.isAndroid) {
      final androidPlugin = _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      await androidPlugin?.requestNotificationsPermission();
      await androidPlugin?.createNotificationChannel(
        const AndroidNotificationChannel(
          _channelId,
          _channelName,
          description: '应用版本更新提醒',
          importance: Importance.defaultImportance,
          playSound: false,
          showBadge: false,
        ),
      );
    }
    _ready = true;

    final launch = await _plugin.getNotificationAppLaunchDetails();
    if (launch?.didNotificationLaunchApp == true) {
      onTapOpenReader();
    }
  }

  /// If a disguise notification is already visible, do nothing.
  Future<void> showUpdateIfNeeded() async {
    if (!_ready) return;
    if (_showing) return;

    const android = AndroidNotificationDetails(
      _channelId,
      _channelName,
      channelDescription: '应用版本更新提醒',
      importance: Importance.defaultImportance,
      priority: Priority.defaultPriority,
      playSound: false,
      enableVibration: false,
      category: AndroidNotificationCategory.status,
      styleInformation: BigTextStyleInformation(
        '发现新版本，建议更新以获得更好的阅读体验。',
        contentTitle: '发现新版本',
        summaryText: '静读',
      ),
    );
    const ios = DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: false,
      presentSound: false,
    );

    await _plugin.show(
      _notifyId,
      '发现新版本',
      '点击查看更新说明',
      const NotificationDetails(android: android, iOS: ios),
      payload: 'open_reader',
    );
    _showing = true;
  }

  Future<void> clear() async {
    await _plugin.cancel(_notifyId);
    _showing = false;
  }

  void markDismissed() {
    _showing = false;
  }
}
