import 'dart:async';
import 'dart:math';
import 'package:flutter/foundation.dart';
import '../models/network_log.dart';
import '../services/websocket_service.dart';
import '../services/notification_service.dart';

enum DetectionMode { ai, manual }

class DashboardProvider extends ChangeNotifier {
  final WebSocketService _wsService;
  final NotificationService _notifService;

  DashboardProvider({
    required WebSocketService wsService,
    required NotificationService notifService,
  })  : _wsService = wsService,
        _notifService = notifService {
    _init();
  }

  DetectionMode _mode = DetectionMode.ai;
  DetectionMode get mode => _mode;
  bool get isAiMode => _mode == DetectionMode.ai;

  final List<NetworkLogEntry> _logs = [];
  List<NetworkLogEntry> get logs => List.unmodifiable(_logs);

  // Stats
  int _totalEvents = 0;
  int _blockedThreats = 0;
  int _criticalAlerts = 0;
  int _packetsPerSec = 0;

  int get totalEvents => _totalEvents;
  int get blockedThreats => _blockedThreats;
  int get criticalAlerts => _criticalAlerts;
  int get packetsPerSec => _packetsPerSec;

  // Threat breakdown for mini chart
  Map<ThreatLevel, int> _threatBreakdown = {};
  Map<ThreatLevel, int> get threatBreakdown => Map.unmodifiable(_threatBreakdown);

  StreamSubscription? _logSub;
  Timer? _ppsTimer;
  int _ppsCount = 0;
  final _rand = Random();

  void _init() {
    _logSub = _wsService.logStream.listen(_onLog);
    _wsService.startMockData();
    _startPpsCounter();
  }

  void _onLog(NetworkLogEntry entry) {
    final newEntry = entry.copyWith(isNew: true);

    // Insert at top, keep max 100
    _logs.insert(0, newEntry);
    if (_logs.length > 100) _logs.removeLast();

    // Update stats
    _totalEvents++;
    _ppsCount++;

    if (entry.threatLevel == ThreatLevel.critical) _criticalAlerts++;
    if (entry.logType == LogType.blocked) _blockedThreats++;

    // Update breakdown
    _threatBreakdown[entry.threatLevel] =
        (_threatBreakdown[entry.threatLevel] ?? 0) + 1;

    // Clear "isNew" flag after animation
    Future.delayed(const Duration(seconds: 2), () {
      final idx = _logs.indexWhere((l) => l.id == newEntry.id);
      if (idx != -1) {
        _logs[idx] = _logs[idx].copyWith(isNew: false);
        notifyListeners();
      }
    });

    // In manual mode, critical threats trigger notification
    if (_mode == DetectionMode.manual &&
        (entry.threatLevel == ThreatLevel.critical ||
            entry.threatLevel == ThreatLevel.high) &&
        entry.confidence != null &&
        entry.confidence! > 0.88) {
      _notifService.simulateManualModeAlert(
        sourceIp: entry.sourceIp,
        attackType: entry.attackType ?? 'Unknown Attack',
        severity: entry.threatLevel,
        confidence: entry.confidence!,
      );
    }

    notifyListeners();
  }

  void _startPpsCounter() {
    _ppsTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      _packetsPerSec = _ppsCount + _rand.nextInt(50);
      _ppsCount = 0;
      notifyListeners();
    });
  }

  void setMode(DetectionMode mode) {
    _mode = mode;
    notifyListeners();
  }

  void toggleMode() {
    _mode =
        _mode == DetectionMode.ai ? DetectionMode.manual : DetectionMode.ai;
    notifyListeners();
  }

  void connectWebSocket(String url) {
    _wsService.stopMockData();
    _wsService.connect(url);
  }

  void useMockData() {
    _wsService.startMockData();
  }

  void clearLogs() {
    _logs.clear();
    notifyListeners();
  }

  @override
  void dispose() {
    _logSub?.cancel();
    _ppsTimer?.cancel();
    super.dispose();
  }
}
