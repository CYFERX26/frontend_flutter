import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import '../models/network_log.dart';

// NOTE: Replace with real firebase_messaging imports when firebase is configured.
// This service is structured to drop in real FCM with minimal changes.

class NotificationService extends ChangeNotifier {
  static final NotificationService _instance = NotificationService._();
  static NotificationService get instance => _instance;
  NotificationService._();

  final StreamController<ThreatNotification> _notifController =
      StreamController<ThreatNotification>.broadcast();
  Stream<ThreatNotification> get notificationStream => _notifController.stream;

  final List<ThreatNotification> _pendingNotifications = [];
  List<ThreatNotification> get pendingNotifications =>
      List.unmodifiable(_pendingNotifications);

  bool _initialized = false;

  Future<void> initialize() async {
    if (_initialized) return;
    _initialized = true;

    // ─── REAL FCM SETUP (uncomment when firebase_options.dart is generated) ───
    // await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
    // final messaging = FirebaseMessaging.instance;
    //
    // await messaging.requestPermission(alert: true, badge: true, sound: true);
    //
    // FirebaseMessaging.onMessage.listen((RemoteMessage message) {
    //   _handleMessage(message.data);
    // });
    //
    // FirebaseMessaging.onMessageOpenedApp.listen((RemoteMessage message) {
    //   _handleMessage(message.data);
    // });
    //
    // final initialMessage = await messaging.getInitialMessage();
    // if (initialMessage != null) {
    //   _handleMessage(initialMessage.data);
    // }
    // ──────────────────────────────────────────────────────────────────────────

    debugPrint('[NotificationService] Initialized (mock mode)');
  }

  // Called by your backend via FCM data payload when AI finds a threat
  // and the system is in MANUAL mode.
  void _handleMessage(Map<String, dynamic> data) {
    try {
      final notif = ThreatNotification.fromJson(data);
      _pendingNotifications.insert(0, notif);
      _notifController.add(notif);
      notifyListeners();
    } catch (e) {
      debugPrint('[NotificationService] Parse error: $e');
    }
  }

  // Call this to simulate receiving a manual-mode FCM notification (for demo)
  void simulateManualModeAlert({
    required String sourceIp,
    required String attackType,
    required ThreatLevel severity,
    required double confidence,
  }) {
    final notif = ThreatNotification(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      sourceIp: sourceIp,
      attackType: attackType,
      severity: severity,
      timestamp: DateTime.now(),
      confidence: confidence,
      message:
          'AI detected $attackType from $sourceIp. Manual action required.',
    );
    _pendingNotifications.insert(0, notif);
    _notifController.add(notif);
    notifyListeners();
  }

  void dismissNotification(String id) {
    _pendingNotifications.removeWhere((n) => n.id == id);
    notifyListeners();
  }

  void clearAll() {
    _pendingNotifications.clear();
    notifyListeners();
  }

  @override
  void dispose() {
    _notifController.close();
    super.dispose();
  }
}
