import 'package:flutter/material.dart';
import '../theme/cyferx_theme.dart';

enum ThreatLevel { critical, high, medium, low, info, benign }

enum LogType {
  attack,
  blocked,
  anomaly,
  normal,
  system,
  firewall,
  auth,
  ddos,
  bruteforce,
}

class NetworkLogEntry {
  final String id;
  final DateTime timestamp;
  final String sourceIp;
  final String destIp;
  final int? sourcePort;
  final int? destPort;
  final String protocol;
  final ThreatLevel threatLevel;
  final LogType logType;
  final String message;
  final String? attackType;
  final double? confidence;
  final Map<String, dynamic>? details;
  final bool isNew;
  final List<Map<String, dynamic>>? shapExplanation;
  final String? detectionSource;
  final bool isPotentialZeroDay;

  NetworkLogEntry({
    required this.id,
    required this.timestamp,
    required this.sourceIp,
    required this.destIp,
    this.sourcePort,
    this.destPort,
    required this.protocol,
    required this.threatLevel,
    required this.logType,
    required this.message,
    this.attackType,
    this.confidence,
    this.details,
    this.isNew = false,
    this.shapExplanation,
    this.detectionSource,
    this.isPotentialZeroDay = false,
  });

  /// Parse from relay_brain alert JSON or from mock/legacy format
  factory NetworkLogEntry.fromJson(Map<String, dynamic> json) {
    // Detect relay_brain alert format (has alert_id + shap_explanation)
    final bool isAlertFormat = json.containsKey('alert_id') ||
        json.containsKey('shap_explanation') ||
        json.containsKey('confidence_score');

    // Parse SHAP explanation
    List<Map<String, dynamic>>? shapExp;
    if (json['shap_explanation'] != null) {
      shapExp = (json['shap_explanation'] as List)
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList();
    }

    if (isAlertFormat) {
      // relay_brain alert payload format
      return NetworkLogEntry(
        id: json['alert_id'] ?? DateTime.now().millisecondsSinceEpoch.toString(),
        timestamp: json['timestamp'] != null
            ? DateTime.tryParse(json['timestamp']) ?? DateTime.now()
            : DateTime.now(),
        sourceIp: json['source_ip'] ?? '0.0.0.0',
        destIp: json['dest_ip'] ?? '0.0.0.0',
        sourcePort: json['src_port'] ?? json['source_port'],
        destPort: json['dst_port'] ?? json['dest_port'],
        protocol: json['protocol'] ?? 'TCP',
        threatLevel: _parseThreatLevel(json['severity']),
        logType: _logTypeFromAttack(json['attack_type']),
        message: json['detection_source'] ?? 'ML Alert',
        attackType: json['attack_type'],
        confidence: json['confidence_score'] != null
            ? (json['confidence_score'] as num).toDouble()
            : null,
        details: json['details'],
        shapExplanation: shapExp,
        detectionSource: json['detection_source'],
        isPotentialZeroDay: json['is_potential_zero_day'] == true,
      );
    }

    // Legacy / mock format
    return NetworkLogEntry(
      id: json['id'] ?? DateTime.now().millisecondsSinceEpoch.toString(),
      timestamp: json['timestamp'] != null
          ? DateTime.parse(json['timestamp'])
          : DateTime.now(),
      sourceIp: json['src_ip'] ?? json['source_ip'] ?? '0.0.0.0',
      destIp: json['dst_ip'] ?? json['dest_ip'] ?? '0.0.0.0',
      sourcePort: json['src_port'] ?? json['source_port'],
      destPort: json['dst_port'] ?? json['dest_port'],
      protocol: json['protocol'] ?? 'TCP',
      threatLevel: _parseThreatLevel(json['threat_level'] ?? json['severity']),
      logType: _parseLogType(json['log_type'] ?? json['type']),
      message: json['message'] ?? json['msg'] ?? 'Network event detected',
      attackType: json['attack_type'],
      confidence: json['confidence'] != null
          ? (json['confidence'] as num).toDouble()
          : null,
      details: json['details'],
      shapExplanation: shapExp,
      detectionSource: json['detection_source'],
      isPotentialZeroDay: json['is_potential_zero_day'] == true,
    );
  }

  /// Map attack_type to a LogType for alert-format messages
  static LogType _logTypeFromAttack(dynamic attackType) {
    final s = attackType?.toString().toLowerCase() ?? '';
    if (s.contains('ddos') || s.contains('dos')) return LogType.ddos;
    if (s.contains('brute') || s.contains('ssh')) return LogType.bruteforce;
    if (s.contains('zero') || s.contains('unknown')) return LogType.anomaly;
    if (s.contains('scan') || s.contains('port')) return LogType.attack;
    if (s.contains('benign') || s.contains('normal')) return LogType.normal;
    return LogType.attack;
  }

  static ThreatLevel _parseThreatLevel(dynamic val) {
    switch (val?.toString().toLowerCase()) {
      case 'critical':
        return ThreatLevel.critical;
      case 'high':
        return ThreatLevel.high;
      case 'medium':
      case 'moderate':
        return ThreatLevel.medium;
      case 'low':
        return ThreatLevel.low;
      case 'benign':
      case 'normal':
        return ThreatLevel.benign;
      default:
        return ThreatLevel.info;
    }
  }

  static LogType _parseLogType(dynamic val) {
    switch (val?.toString().toLowerCase()) {
      case 'attack':
        return LogType.attack;
      case 'blocked':
        return LogType.blocked;
      case 'anomaly':
        return LogType.anomaly;
      case 'firewall':
        return LogType.firewall;
      case 'auth':
        return LogType.auth;
      case 'ddos':
        return LogType.ddos;
      case 'bruteforce':
        return LogType.bruteforce;
      case 'system':
        return LogType.system;
      default:
        return LogType.normal;
    }
  }

  Color get threatColor {
    switch (threatLevel) {
      case ThreatLevel.critical:
        return CyferxTheme.threatCritical;
      case ThreatLevel.high:
        return CyferxTheme.threatHigh;
      case ThreatLevel.medium:
        return CyferxTheme.threatMedium;
      case ThreatLevel.low:
        return CyferxTheme.threatLow;
      case ThreatLevel.benign:
        return CyferxTheme.accentNeon;
      case ThreatLevel.info:
        return CyferxTheme.threatInfo;
    }
  }

  String get threatLabel {
    switch (threatLevel) {
      case ThreatLevel.critical:
        return 'CRITICAL';
      case ThreatLevel.high:
        return 'HIGH';
      case ThreatLevel.medium:
        return 'MEDIUM';
      case ThreatLevel.low:
        return 'LOW';
      case ThreatLevel.benign:
        return 'BENIGN';
      case ThreatLevel.info:
        return 'INFO';
    }
  }

  String get logTypeIcon {
    switch (logType) {
      case LogType.attack:
        return '⚔️';
      case LogType.blocked:
        return '🛡️';
      case LogType.anomaly:
        return '⚠️';
      case LogType.firewall:
        return '🔥';
      case LogType.auth:
        return '🔐';
      case LogType.ddos:
        return '💣';
      case LogType.bruteforce:
        return '🔨';
      case LogType.system:
        return '⚙️';
      case LogType.normal:
        return '📡';
    }
  }

  bool get hasShapData =>
      shapExplanation != null && shapExplanation!.isNotEmpty;

  NetworkLogEntry copyWith({bool? isNew}) {
    return NetworkLogEntry(
      id: id,
      timestamp: timestamp,
      sourceIp: sourceIp,
      destIp: destIp,
      sourcePort: sourcePort,
      destPort: destPort,
      protocol: protocol,
      threatLevel: threatLevel,
      logType: logType,
      message: message,
      attackType: attackType,
      confidence: confidence,
      details: details,
      isNew: isNew ?? this.isNew,
      shapExplanation: shapExplanation,
      detectionSource: detectionSource,
      isPotentialZeroDay: isPotentialZeroDay,
    );
  }
}

// FCM Notification Model
class ThreatNotification {
  final String id;
  final String sourceIp;
  final String attackType;
  final ThreatLevel severity;
  final DateTime timestamp;
  final double confidence;
  final String message;

  ThreatNotification({
    required this.id,
    required this.sourceIp,
    required this.attackType,
    required this.severity,
    required this.timestamp,
    required this.confidence,
    required this.message,
  });

  factory ThreatNotification.fromJson(Map<String, dynamic> json) {
    return ThreatNotification(
      id: json['id'] ?? '',
      sourceIp: json['source_ip'] ?? '0.0.0.0',
      attackType: json['attack_type'] ?? 'Unknown',
      severity: NetworkLogEntry._parseThreatLevel(json['severity']),
      timestamp: DateTime.now(),
      confidence: (json['confidence'] ?? 0.9) as double,
      message: json['message'] ?? 'Threat detected. Manual action required.',
    );
  }
}
