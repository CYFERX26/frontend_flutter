/// SOAR Playbook Execution Engine
///
/// Core service that loads playbook definitions, evaluates triggers against 
/// incoming network events, and orchestrates multi-step automated response.

import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show rootBundle;
import '../models/network_log.dart';
import '../models/soar_playbook.dart';

class SoarEngine extends ChangeNotifier {
  final List<SoarPlaybook> _playbooks = [];
  final List<PlaybookExecution> _executionHistory = [];
  final Set<String> _currentlyProcessingIps = {};
  final _rand = Random();

  // Callback to actually send the block command via WebSocket
  void Function(String ip, int time)? onBlockIp;

  List<SoarPlaybook> get playbooks => List.unmodifiable(_playbooks);
  List<PlaybookExecution> get executionHistory =>
      List.unmodifiable(_executionHistory);

  int get totalExecutions => _executionHistory.length;
  int get activeExecutions =>
      _executionHistory.where((e) => e.isRunning).length;

  PlaybookExecution? get latestExecution =>
      _executionHistory.isNotEmpty ? _executionHistory.first : null;

  /// Initialize: load bundled playbooks from assets (or embedded defaults).
  Future<void> initialize() async {
    _playbooks.clear();

    // Try loading from assets first; fall back to embedded defaults
    for (final name in [
      'malicious_ip_response',
      'ddos_mitigation',
      'brute_force_response',
    ]) {
      try {
        final jsonStr =
            await rootBundle.loadString('assets/playbooks/$name.json');
        _playbooks.add(SoarPlaybook.fromJson(jsonDecode(jsonStr)));
        debugPrint('[SOAR] ✅ Loaded playbook: $name from assets');
      } catch (_) {
        // Fall back to embedded default
        final pb = _getEmbeddedPlaybook(name);
        if (pb != null) {
          _playbooks.add(pb);
          debugPrint('[SOAR] ✅ Loaded playbook: $name (embedded)');
        }
      }
    }

    debugPrint('[SOAR] Engine initialized with ${_playbooks.length} playbooks');
    notifyListeners();
  }

  /// Evaluate an incoming network log entry and execute matching playbooks.
  Future<void> evaluateAndExecute(NetworkLogEntry entry) async {
    // Prevent duplicate processing of the same IP while a playbook is running
    if (_currentlyProcessingIps.contains(entry.sourceIp)) return;

    // Only trigger on non-benign threats
    if (entry.threatLevel == ThreatLevel.benign ||
        entry.threatLevel == ThreatLevel.info) {
      return;
    }

    // Find the best matching playbook
    final playbook = _findMatchingPlaybook(entry);
    if (playbook == null) {
      // Fallback: No playbook matched but threat is real — direct block
      if (onBlockIp != null &&
          entry.threatLevel != ThreatLevel.benign &&
          entry.threatLevel != ThreatLevel.info) {
        onBlockIp!(entry.sourceIp, 15);
        debugPrint(
            '[SOAR] ⚡ Fallback direct-block for ${entry.sourceIp} '
            '(no playbook matched, severity: ${entry.threatLevel.name})');
      }
      return;
    }

    _currentlyProcessingIps.add(entry.sourceIp);

    try {
      await _executePlaybook(playbook, entry);
    } finally {
      _currentlyProcessingIps.remove(entry.sourceIp);
    }
  }

  /// Find the first playbook whose trigger conditions match the entry.
  SoarPlaybook? _findMatchingPlaybook(NetworkLogEntry entry) {
    for (final pb in _playbooks) {
      final trigger = pb.trigger;

      // Check severity match
      final severity = entry.threatLevel.name.toLowerCase();
      if (trigger.severities.isNotEmpty &&
          !trigger.severities.contains(severity)) {
        continue;
      }

      // Check confidence threshold
      // For live alerts: null confidence means the AI model already decided
      // it's a threat, so treat as full confidence (1.0)
      final confidence = entry.confidence ?? 1.0;
      if (confidence < trigger.minConfidence) continue;

      // Check attack type match (if specified)
      if (trigger.attackTypes.isNotEmpty) {
        final attackStr = (entry.attackType ?? entry.logType.name).toLowerCase();
        final matched = trigger.attackTypes
            .any((at) => attackStr.contains(at) || at.contains(attackStr));
        if (!matched) continue;
      }

      return pb;
    }
    return null;
  }

  /// Execute a playbook step-by-step with simulated delays for demo realism.
  Future<void> _executePlaybook(
      SoarPlaybook playbook, NetworkLogEntry entry) async {
    final executionId =
        'EXEC-${DateTime.now().millisecondsSinceEpoch}-${_rand.nextInt(9999)}';

    var execution = PlaybookExecution(
      id: executionId,
      playbookName: playbook.name,
      triggerIp: entry.sourceIp,
      attackType: entry.attackType ?? entry.logType.name,
      status: PlaybookExecutionStatus.running,
      stepResults: [],
      startTime: DateTime.now(),
    );

    _executionHistory.insert(0, execution);
    if (_executionHistory.length > 20) _executionHistory.removeLast();
    notifyListeners();

    debugPrint(
        '[SOAR] 🚀 Executing playbook: "${playbook.name}" for IP: ${entry.sourceIp}');

    // Track simulated context data across steps
    final context = <String, dynamic>{
      'source_ip': entry.sourceIp,
      'dest_ip': entry.destIp,
      'confidence': entry.confidence ?? 0.0,
      'attack_type': entry.attackType ?? entry.logType.name,
      'severity': entry.threatLevel.name,
    };

    String? currentStepId =
        playbook.executionFlow.isNotEmpty ? playbook.executionFlow[0].id : null;
    bool shouldBlock = true;
    String? ticketNumber;
    String actionTaken = 'monitored';

    while (currentStepId != null) {
      final step = playbook.executionFlow
          .cast<PlaybookStep?>()
          .firstWhere((s) => s?.id == currentStepId, orElse: () => null);
      if (step == null) break;

      // Add pending step
      final stepResult = StepResult(
        stepId: step.id,
        stepName: step.name,
        stepType: step.type,
        status: StepStatus.running,
      );

      execution = execution.copyWith(
        stepResults: [...execution.stepResults, stepResult],
      );
      _updateExecution(execution);

      // Simulate execution delay (300-800ms per step)
      await Future.delayed(
          Duration(milliseconds: 300 + _rand.nextInt(500)));

      // Execute the step and produce output
      Map<String, dynamic> stepOutput;
      try {
        stepOutput = _simulateStep(step, context, entry);
      } catch (e) {
        // Step failed
        final failedResult = stepResult.copyWith(
          status: StepStatus.failed,
          errorMessage: e.toString(),
          duration: const Duration(milliseconds: 500),
        );
        final updatedResults = List<StepResult>.from(execution.stepResults);
        updatedResults[updatedResults.length - 1] = failedResult;
        execution = execution.copyWith(
          status: PlaybookExecutionStatus.failed,
          stepResults: updatedResults,
          endTime: DateTime.now(),
        );
        _updateExecution(execution);
        debugPrint('[SOAR] ❌ Step "${step.name}" failed: $e');
        return;
      }

      // Update step result to completed
      final completedResult = stepResult.copyWith(
        status: StepStatus.completed,
        outputData: stepOutput,
        duration: Duration(milliseconds: 300 + _rand.nextInt(500)),
      );
      final updatedResults = List<StepResult>.from(execution.stepResults);
      updatedResults[updatedResults.length - 1] = completedResult;
      execution = execution.copyWith(stepResults: updatedResults);
      _updateExecution(execution);

      // Merge output into context
      context.addAll(stepOutput);

      debugPrint(
          '[SOAR] ✅ Step "${step.name}" completed: ${stepOutput.keys.join(', ')}');

      // Determine next step (handle conditional branching)
      if (step.condition != null) {
        shouldBlock = _evaluateCondition(step.condition!, context);
        currentStepId = shouldBlock
            ? step.condition!.nextOnTrue
            : step.condition!.nextOnFalse;
        if (!shouldBlock) actionTaken = 'escalated';
      } else {
        currentStepId = step.next;
      }

      // Perform actual actions for special step types
      if (step.type == 'action' && step.id.contains('block')) {
        if (onBlockIp != null) {
          final duration = step.input['duration'] ?? 900; // default 15 min
          onBlockIp!(entry.sourceIp, (duration is int) ? duration ~/ 60 : 15);
          actionTaken = 'blocked';
          debugPrint(
              '[SOAR] 🛡️ Firewall block executed for ${entry.sourceIp}');
        }
      }

      if (stepOutput.containsKey('ticket_number')) {
        ticketNumber = stepOutput['ticket_number'];
      }
    }

    // Finalize execution
    execution = execution.copyWith(
      status: shouldBlock
          ? PlaybookExecutionStatus.completed
          : PlaybookExecutionStatus.escalated,
      endTime: DateTime.now(),
      actionTaken: actionTaken,
      ticketNumber: ticketNumber,
    );
    _updateExecution(execution);

    debugPrint(
        '[SOAR] 🏁 Playbook "${playbook.name}" finished. Action: $actionTaken | Ticket: $ticketNumber');
  }

  /// Simulate executing a step and return output data.
  Map<String, dynamic> _simulateStep(
      PlaybookStep step, Map<String, dynamic> ctx, NetworkLogEntry entry) {
    switch (step.type) {
      case 'data_operation':
        return {
          'extracted_ip': entry.sourceIp,
          'indicator_type': 'ip_address',
          'observable_count': 1,
        };

      case 'threat_intel':
        final positives = 5 + _rand.nextInt(60);
        final total = 70 + _rand.nextInt(20);
        return {
          'reputation_score': '$positives/$total',
          'malicious_count': positives,
          'total_scanners': total,
          'is_known_threat': positives >= 5,
          'threat_categories': [
            'malware',
            'botnet',
            'scanner'
          ].sublist(0, 1 + _rand.nextInt(3)),
        };

      case 'action':
        if (step.id.contains('block') || step.id.contains('firewall')) {
          final ruleId = 'FW-${_rand.nextInt(99999).toString().padLeft(5, '0')}';
          return {
            'block_status': 'success',
            'rule_id': ruleId,
            'chain': 'INPUT',
            'action': 'DROP',
            'applied_at': DateTime.now().toIso8601String(),
          };
        }
        return {'action_status': 'completed'};

      case 'notification':
        if (step.id.contains('ticket') || step.id.contains('create')) {
          final ticketNum = 'INC${_rand.nextInt(9999999).toString().padLeft(7, '0')}';
          return {
            'ticket_number': ticketNum,
            'ticket_status': 'created',
            'priority': 'P2',
            'assigned_to': 'SOC Team',
          };
        }
        if (step.id.contains('slack') || step.id.contains('notify')) {
          return {
            'notification_sent': true,
            'channel': '#security-alerts',
            'message_id': 'msg_${_rand.nextInt(999999)}',
          };
        }
        if (step.id.contains('analyst') || step.id.contains('email')) {
          return {
            'email_sent': true,
            'recipient': 'soc-analysts@cyferx.io',
            'escalation_level': 'L2',
          };
        }
        return {'notification_status': 'sent'};

      default:
        return {'status': 'completed'};
    }
  }

  /// Evaluate a conditional expression (simplified for demo).
  bool _evaluateCondition(StepCondition condition, Map<String, dynamic> ctx) {
    // For demo: if malicious_count exists and >= 5, condition is true
    final malCount = ctx['malicious_count'];
    if (malCount is int) return malCount >= 5;
    return true; // Default: proceed with blocking
  }

  /// Update an execution in the history list and notify listeners.
  void _updateExecution(PlaybookExecution exec) {
    final idx = _executionHistory.indexWhere((e) => e.id == exec.id);
    if (idx != -1) {
      _executionHistory[idx] = exec;
    }
    notifyListeners();
  }

  // ─── Embedded Default Playbooks ───────────────────────────────────────────

  SoarPlaybook? _getEmbeddedPlaybook(String name) {
    switch (name) {
      case 'malicious_ip_response':
        return _maliciousIpPlaybook();
      case 'ddos_mitigation':
        return _ddosMitigationPlaybook();
      case 'brute_force_response':
        return _bruteForcePlaybook();
      default:
        return null;
    }
  }

  SoarPlaybook _maliciousIpPlaybook() {
    return const SoarPlaybook(
      name: 'Malicious IP Automated Response',
      description:
          'Detects malicious IPs from network analysis and automatically blocks them after threat intel validation',
      version: '1.0.0',
      trigger: PlaybookTrigger(
        type: 'alert_generated',
        severities: ['low', 'medium', 'high', 'critical'],
        minConfidence: 0.60,
        indicatorTypes: ['ip_address'],
      ),
      executionFlow: [
        PlaybookStep(
          id: 'extract_ip',
          type: 'data_operation',
          name: 'Extract Malicious IP',
          next: 'check_reputation',
        ),
        PlaybookStep(
          id: 'check_reputation',
          type: 'threat_intel',
          name: 'Validate with Threat Intelligence',
          tool: 'virus_total',
          condition: StepCondition(
            expression: 'malicious_count >= 5',
            nextOnTrue: 'block_ip_firewall',
            nextOnFalse: 'escalate_analyst',
          ),
        ),
        PlaybookStep(
          id: 'block_ip_firewall',
          type: 'action',
          name: 'Block IP on Firewall',
          tool: 'iptables',
          input: {'action': 'block', 'chain': 'INPUT', 'rule': 'DROP', 'duration': 900},
          next: 'create_ticket',
        ),
        PlaybookStep(
          id: 'create_ticket',
          type: 'notification',
          name: 'Create Incident Ticket',
          tool: 'service_now',
          next: 'send_notification',
        ),
        PlaybookStep(
          id: 'send_notification',
          type: 'notification',
          name: 'Alert SOC on Slack',
          tool: 'slack',
        ),
        PlaybookStep(
          id: 'escalate_analyst',
          type: 'notification',
          name: 'Escalate to Analyst',
          tool: 'email',
        ),
      ],
      timeoutSeconds: 60,
    );
  }

  SoarPlaybook _ddosMitigationPlaybook() {
    return const SoarPlaybook(
      name: 'DDoS Mitigation Response',
      description:
          'Automated response to DDoS attacks — rate-limits and blocks attack sources',
      version: '1.0.0',
      trigger: PlaybookTrigger(
        type: 'alert_generated',
        severities: ['low', 'medium', 'high', 'critical'],
        minConfidence: 0.60,
        attackTypes: ['ddos', 'dos', 'syn flood', 'flood'],
      ),
      executionFlow: [
        PlaybookStep(
          id: 'extract_ip',
          type: 'data_operation',
          name: 'Extract Attack Source',
          next: 'analyze_traffic',
        ),
        PlaybookStep(
          id: 'analyze_traffic',
          type: 'threat_intel',
          name: 'Analyze Traffic Pattern',
          tool: 'traffic_analyzer',
          condition: StepCondition(
            expression: 'packets_per_sec > 1000',
            nextOnTrue: 'block_ip_firewall',
            nextOnFalse: 'rate_limit',
          ),
        ),
        PlaybookStep(
          id: 'block_ip_firewall',
          type: 'action',
          name: 'Block Source IP',
          tool: 'iptables',
          input: {'action': 'block', 'chain': 'INPUT', 'rule': 'DROP', 'duration': 3600},
          next: 'create_ticket',
        ),
        PlaybookStep(
          id: 'rate_limit',
          type: 'action',
          name: 'Apply Rate Limiting',
          tool: 'iptables',
          next: 'create_ticket',
        ),
        PlaybookStep(
          id: 'create_ticket',
          type: 'notification',
          name: 'Create DDoS Incident Ticket',
          tool: 'service_now',
          next: 'send_slack_alert',
        ),
        PlaybookStep(
          id: 'send_slack_alert',
          type: 'notification',
          name: 'Alert SOC Team',
          tool: 'slack',
        ),
      ],
      timeoutSeconds: 30,
    );
  }

  SoarPlaybook _bruteForcePlaybook() {
    return const SoarPlaybook(
      name: 'Brute Force Response',
      description:
          'Responds to brute-force login attempts by blocking and creating audit trail',
      version: '1.0.0',
      trigger: PlaybookTrigger(
        type: 'alert_generated',
        severities: ['low', 'medium', 'high', 'critical'],
        minConfidence: 0.60,
        attackTypes: ['brute force', 'bruteforce', 'ssh', 'credential stuffing'],
      ),
      executionFlow: [
        PlaybookStep(
          id: 'extract_ip',
          type: 'data_operation',
          name: 'Extract Attacker IP',
          next: 'check_reputation',
        ),
        PlaybookStep(
          id: 'check_reputation',
          type: 'threat_intel',
          name: 'Check IP Reputation',
          tool: 'virus_total',
          condition: StepCondition(
            expression: 'malicious_count >= 3',
            nextOnTrue: 'block_ip_firewall',
            nextOnFalse: 'escalate_analyst',
          ),
        ),
        PlaybookStep(
          id: 'block_ip_firewall',
          type: 'action',
          name: 'Block Attacker',
          tool: 'iptables',
          input: {'action': 'block', 'chain': 'INPUT', 'rule': 'DROP', 'duration': 1800},
          next: 'create_ticket',
        ),
        PlaybookStep(
          id: 'create_ticket',
          type: 'notification',
          name: 'Log Incident',
          tool: 'service_now',
          next: 'notify_soc',
        ),
        PlaybookStep(
          id: 'notify_soc',
          type: 'notification',
          name: 'Notify SOC',
          tool: 'slack',
        ),
        PlaybookStep(
          id: 'escalate_analyst',
          type: 'notification',
          name: 'Escalate for Review',
          tool: 'email',
        ),
      ],
      timeoutSeconds: 45,
    );
  }

  @override
  void dispose() {
    super.dispose();
  }
}
