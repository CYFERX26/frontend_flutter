/// SOAR (Security Orchestration, Automation, and Response) Playbook Models
///
/// These models represent industry-standard SOAR playbook JSON definitions
/// and their runtime execution state.

import 'package:flutter/foundation.dart';

// ─── Playbook Definition Models ─────────────────────────────────────────────

/// Represents a complete SOAR playbook definition loaded from JSON.
class SoarPlaybook {
  final String name;
  final String description;
  final String version;
  final String inputType;
  final PlaybookTrigger trigger;
  final List<PlaybookStep> executionFlow;
  final int timeoutSeconds;
  final ErrorHandlingConfig errorHandling;

  const SoarPlaybook({
    required this.name,
    required this.description,
    this.version = '1.0.0',
    this.inputType = 'alert',
    required this.trigger,
    required this.executionFlow,
    this.timeoutSeconds = 60,
    this.errorHandling = const ErrorHandlingConfig(),
  });

  factory SoarPlaybook.fromJson(Map<String, dynamic> json) {
    return SoarPlaybook(
      name: json['name'] ?? 'Unnamed Playbook',
      description: json['description'] ?? '',
      version: json['version'] ?? '1.0.0',
      inputType: json['inputType'] ?? 'alert',
      trigger: PlaybookTrigger.fromJson(json['trigger'] ?? {}),
      executionFlow: (json['executionFlow'] as List? ?? [])
          .map((s) => PlaybookStep.fromJson(s))
          .toList(),
      timeoutSeconds: json['timeout'] ?? 60,
      errorHandling:
          ErrorHandlingConfig.fromJson(json['error_handling'] ?? {}),
    );
  }
}

/// Trigger conditions that determine when a playbook should fire.
class PlaybookTrigger {
  final String type;
  final List<String> severities;
  final double minConfidence;
  final List<String> indicatorTypes;
  final List<String> attackTypes;

  const PlaybookTrigger({
    this.type = 'alert_generated',
    this.severities = const ['high', 'critical'],
    this.minConfidence = 0.85,
    this.indicatorTypes = const ['ip_address'],
    this.attackTypes = const [],
  });

  factory PlaybookTrigger.fromJson(Map<String, dynamic> json) {
    final conditions = json['conditions'] ?? {};
    return PlaybookTrigger(
      type: json['type'] ?? 'alert_generated',
      severities: _toStringList(conditions['severity']),
      minConfidence: _parseConfidence(conditions['confidence']),
      indicatorTypes: _toStringList(conditions['indicator_type']),
      attackTypes: _toStringList(conditions['attack_types']),
    );
  }

  static List<String> _toStringList(dynamic val) {
    if (val == null) return [];
    if (val is List) return val.map((e) => e.toString().toLowerCase()).toList();
    return [val.toString().toLowerCase()];
  }

  static double _parseConfidence(dynamic val) {
    if (val == null) return 0.85;
    final s = val.toString().replaceAll(RegExp(r'[>=<\s]'), '');
    return double.tryParse(s) ?? 0.85;
  }
}

/// A single step in the playbook execution flow.
class PlaybookStep {
  final String id;
  final String type; // data_operation, threat_intel, action, notification
  final String name;
  final String? tool;
  final Map<String, dynamic> input;
  final Map<String, dynamic> output;
  final StepCondition? condition;
  final String? next;

  const PlaybookStep({
    required this.id,
    required this.type,
    required this.name,
    this.tool,
    this.input = const {},
    this.output = const {},
    this.condition,
    this.next,
  });

  factory PlaybookStep.fromJson(Map<String, dynamic> json) {
    return PlaybookStep(
      id: json['id'] ?? 'unknown',
      type: json['type'] ?? 'action',
      name: json['name'] ?? 'Unnamed Step',
      tool: json['tool'],
      input: Map<String, dynamic>.from(json['input'] ?? {}),
      output: Map<String, dynamic>.from(json['output'] ?? {}),
      condition: json['condition'] != null
          ? StepCondition.fromJson(json['condition'])
          : null,
      next: json['next'],
    );
  }

  /// Icon for this step type.
  String get icon {
    switch (type) {
      case 'data_operation':
        return '🔍';
      case 'threat_intel':
        return '🧠';
      case 'action':
        return '⚡';
      case 'notification':
        return '📢';
      default:
        return '⚙️';
    }
  }
}

/// Conditional branching for playbook steps.
class StepCondition {
  final String expression;
  final String? nextOnTrue;
  final String? nextOnFalse;

  const StepCondition({
    required this.expression,
    this.nextOnTrue,
    this.nextOnFalse,
  });

  factory StepCondition.fromJson(Map<String, dynamic> json) {
    return StepCondition(
      expression: json['if'] ?? '',
      nextOnTrue: json['next'],
      nextOnFalse: json['else'],
    );
  }
}

/// Error handling configuration.
class ErrorHandlingConfig {
  final String onFailure;
  final int retryCount;
  final int retryIntervalSeconds;

  const ErrorHandlingConfig({
    this.onFailure = 'notify_admin',
    this.retryCount = 3,
    this.retryIntervalSeconds = 5,
  });

  factory ErrorHandlingConfig.fromJson(Map<String, dynamic> json) {
    return ErrorHandlingConfig(
      onFailure: json['on_failure'] ?? 'notify_admin',
      retryCount: json['retry_count'] ?? 3,
      retryIntervalSeconds: json['retry_interval'] ?? 5,
    );
  }
}

// ─── Runtime Execution Models ───────────────────────────────────────────────

enum PlaybookExecutionStatus { pending, running, completed, failed, escalated }
enum StepStatus { pending, running, completed, failed, skipped }

/// Tracks a single playbook step execution result.
class StepResult {
  final String stepId;
  final String stepName;
  final String stepType;
  final StepStatus status;
  final Map<String, dynamic> outputData;
  final Duration duration;
  final String? errorMessage;

  const StepResult({
    required this.stepId,
    required this.stepName,
    required this.stepType,
    required this.status,
    this.outputData = const {},
    this.duration = Duration.zero,
    this.errorMessage,
  });

  StepResult copyWith({
    StepStatus? status,
    Map<String, dynamic>? outputData,
    Duration? duration,
    String? errorMessage,
  }) {
    return StepResult(
      stepId: stepId,
      stepName: stepName,
      stepType: stepType,
      status: status ?? this.status,
      outputData: outputData ?? this.outputData,
      duration: duration ?? this.duration,
      errorMessage: errorMessage ?? this.errorMessage,
    );
  }
}

/// Tracks a complete playbook execution lifecycle.
class PlaybookExecution {
  final String id;
  final String playbookName;
  final String triggerIp;
  final String? attackType;
  final PlaybookExecutionStatus status;
  final List<StepResult> stepResults;
  final DateTime startTime;
  final DateTime? endTime;
  final String? actionTaken;
  final String? ticketNumber;

  const PlaybookExecution({
    required this.id,
    required this.playbookName,
    required this.triggerIp,
    this.attackType,
    required this.status,
    required this.stepResults,
    required this.startTime,
    this.endTime,
    this.actionTaken,
    this.ticketNumber,
  });

  Duration get elapsed =>
      (endTime ?? DateTime.now()).difference(startTime);

  bool get isRunning => status == PlaybookExecutionStatus.running;
  bool get isCompleted => status == PlaybookExecutionStatus.completed;
  bool get isFailed => status == PlaybookExecutionStatus.failed;

  int get completedSteps =>
      stepResults.where((s) => s.status == StepStatus.completed).length;

  PlaybookExecution copyWith({
    PlaybookExecutionStatus? status,
    List<StepResult>? stepResults,
    DateTime? endTime,
    String? actionTaken,
    String? ticketNumber,
  }) {
    return PlaybookExecution(
      id: id,
      playbookName: playbookName,
      triggerIp: triggerIp,
      attackType: attackType,
      status: status ?? this.status,
      stepResults: stepResults ?? this.stepResults,
      startTime: startTime,
      endTime: endTime ?? this.endTime,
      actionTaken: actionTaken ?? this.actionTaken,
      ticketNumber: ticketNumber ?? this.ticketNumber,
    );
  }
}
