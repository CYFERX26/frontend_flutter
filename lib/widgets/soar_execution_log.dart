import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../models/soar_playbook.dart';
import '../services/dashboard_provider.dart';
import '../theme/cyferx_theme.dart';

/// Widget displaying real-time SOAR playbook execution progress.
/// Shows animated step-by-step execution with status indicators.
class SoarExecutionLog extends StatelessWidget {
  const SoarExecutionLog({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<DashboardProvider>(
      builder: (ctx, provider, _) {
        final executions = provider.soarExecutions;
        if (executions.isEmpty) {
          return _buildEmptyState();
        }

        // Show latest execution prominently, rest as compact list
        final latest = executions.first;
        final older = executions.length > 1 ? executions.sublist(1, executions.length.clamp(0, 6)) : <PlaybookExecution>[];

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Active / Latest execution
            _ActiveExecutionCard(execution: latest),
            if (older.isNotEmpty) ...[
              const SizedBox(height: 12),
              Text(
                'RECENT EXECUTIONS',
                style: GoogleFonts.orbitron(
                  color: CyferxTheme.textMuted,
                  fontSize: 9,
                  letterSpacing: 1.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 6),
              ...older.map((e) => _CompactExecutionRow(execution: e)),
            ],
          ],
        );
      },
    );
  }

  Widget _buildEmptyState() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(10),
        color: CyferxTheme.accentCyan.withOpacity(0.03),
        border: Border.all(color: CyferxTheme.borderSubtle),
      ),
      child: Row(
        children: [
          Icon(Icons.play_circle_outline,
              size: 20, color: CyferxTheme.textMuted),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'No playbook executions yet.\nEnable AI mode to trigger SOAR responses.',
              style: TextStyle(color: CyferxTheme.textMuted, fontSize: 11),
            ),
          ),
        ],
      ),
    );
  }
}

/// Card showing the details of the latest/active playbook execution.
class _ActiveExecutionCard extends StatelessWidget {
  final PlaybookExecution execution;
  const _ActiveExecutionCard({required this.execution});

  @override
  Widget build(BuildContext context) {
    final isRunning = execution.isRunning;
    final color = _statusColor;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        color: color.withOpacity(0.04),
        border: Border.all(color: color.withOpacity(0.3), width: 1.5),
        boxShadow: isRunning
            ? [
                BoxShadow(
                  color: color.withOpacity(0.1),
                  blurRadius: 12,
                  spreadRadius: -2,
                ),
              ]
            : null,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Row(
            children: [
              _StatusIcon(status: execution.status, color: color),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      execution.playbookName,
                      style: GoogleFonts.spaceGrotesk(
                        color: CyferxTheme.textPrimary,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    Text(
                      '${execution.triggerIp} • ${execution.attackType ?? "Unknown"}',
                      style: GoogleFonts.robotoMono(
                        color: color.withOpacity(0.8),
                        fontSize: 10,
                      ),
                    ),
                  ],
                ),
              ),
              _StatusBadge(status: execution.status),
            ],
          ),

          const SizedBox(height: 10),

          // Step progress
          ...execution.stepResults.asMap().entries.map((entry) {
            final idx = entry.key;
            final step = entry.value;
            return _StepRow(
              step: step,
              isLast: idx == execution.stepResults.length - 1,
            );
          }),

          // Summary footer
          if (!isRunning) ...[
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(6),
                color: CyferxTheme.bgDeep,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (execution.actionTaken != null)
                    Text(
                      'Action: ${execution.actionTaken!.toUpperCase()}',
                      style: TextStyle(
                        color: color,
                        fontSize: 9,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.5,
                      ),
                    ),
                  if (execution.ticketNumber != null) ...[
                    Text(' • ',
                        style: TextStyle(
                            color: CyferxTheme.textMuted, fontSize: 9)),
                    Text(
                      execution.ticketNumber!,
                      style: GoogleFonts.robotoMono(
                        color: CyferxTheme.textSecondary,
                        fontSize: 9,
                      ),
                    ),
                  ],
                  const Spacer(),
                  Text(
                    '${execution.elapsed.inMilliseconds}ms',
                    style: GoogleFonts.robotoMono(
                      color: CyferxTheme.textMuted,
                      fontSize: 9,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Color get _statusColor {
    switch (execution.status) {
      case PlaybookExecutionStatus.running:
        return CyferxTheme.accentCyan;
      case PlaybookExecutionStatus.completed:
        return CyferxTheme.accentNeon;
      case PlaybookExecutionStatus.failed:
        return CyferxTheme.threatCritical;
      case PlaybookExecutionStatus.escalated:
        return CyferxTheme.accentPurple;
      case PlaybookExecutionStatus.pending:
        return CyferxTheme.textMuted;
    }
  }
}

/// Single step row showing status, name, and output summary.
class _StepRow extends StatelessWidget {
  final StepResult step;
  final bool isLast;
  const _StepRow({required this.step, required this.isLast});

  @override
  Widget build(BuildContext context) {
    final color = _stepColor;
    final isRunning = step.status == StepStatus.running;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Timeline connector
        SizedBox(
          width: 20,
          child: Column(
            children: [
              Container(
                width: 10,
                height: 10,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: step.status == StepStatus.pending
                      ? Colors.transparent
                      : color.withOpacity(0.2),
                  border: Border.all(color: color, width: 1.5),
                ),
                child: step.status == StepStatus.completed
                    ? Icon(Icons.check, size: 6, color: color)
                    : isRunning
                        ? SizedBox(
                            width: 6,
                            height: 6,
                            child: CircularProgressIndicator(
                              strokeWidth: 1.5,
                              color: color,
                            ),
                          )
                        : null,
              ),
              if (!isLast)
                Container(
                  width: 1.5,
                  height: 18,
                  color: color.withOpacity(0.2),
                ),
            ],
          ),
        ),
        const SizedBox(width: 6),
        // Step info
        Expanded(
          child: Padding(
            padding: EdgeInsets.only(bottom: isLast ? 0 : 6),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      _stepIcon,
                      style: const TextStyle(fontSize: 10),
                    ),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        step.stepName,
                        style: TextStyle(
                          color: isRunning
                              ? CyferxTheme.textPrimary
                              : step.status == StepStatus.completed
                                  ? CyferxTheme.textSecondary
                                  : CyferxTheme.textMuted,
                          fontSize: 10,
                          fontWeight:
                              isRunning ? FontWeight.w700 : FontWeight.w500,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    if (step.status == StepStatus.completed &&
                        step.duration > Duration.zero)
                      Text(
                        '${step.duration.inMilliseconds}ms',
                        style: GoogleFonts.robotoMono(
                          color: CyferxTheme.textMuted,
                          fontSize: 8,
                        ),
                      ),
                  ],
                ),
                // Show key output data
                if (step.status == StepStatus.completed &&
                    step.outputData.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: _buildOutputChips(step.outputData),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildOutputChips(Map<String, dynamic> output) {
    // Show max 2 interesting fields
    final interesting = <String, String>{};
    for (final key in output.keys) {
      if (interesting.length >= 2) break;
      final val = output[key];
      if (val == null) continue;
      if (key == 'reputation_score' ||
          key == 'rule_id' ||
          key == 'ticket_number' ||
          key == 'block_status' ||
          key == 'malicious_count' ||
          key == 'notification_sent' ||
          key == 'email_sent' ||
          key == 'channel') {
        interesting[_formatKey(key)] = val.toString();
      }
    }
    if (interesting.isEmpty) return const SizedBox.shrink();

    return Wrap(
      spacing: 4,
      children: interesting.entries.map((e) {
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(3),
            color: CyferxTheme.accentCyan.withOpacity(0.06),
          ),
          child: Text(
            '${e.key}: ${e.value}',
            style: GoogleFonts.robotoMono(
              color: CyferxTheme.textMuted,
              fontSize: 8,
            ),
          ),
        );
      }).toList(),
    );
  }

  String _formatKey(String key) {
    return key.replaceAll('_', ' ').split(' ').map((w) {
      if (w.isEmpty) return w;
      return w[0].toUpperCase() + w.substring(1);
    }).join(' ');
  }

  String get _stepIcon {
    switch (step.stepType) {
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

  Color get _stepColor {
    switch (step.status) {
      case StepStatus.completed:
        return CyferxTheme.accentNeon;
      case StepStatus.running:
        return CyferxTheme.accentCyan;
      case StepStatus.failed:
        return CyferxTheme.threatCritical;
      case StepStatus.skipped:
        return CyferxTheme.textMuted;
      case StepStatus.pending:
        return CyferxTheme.textMuted;
    }
  }
}

/// Animated status icon for the execution header.
class _StatusIcon extends StatelessWidget {
  final PlaybookExecutionStatus status;
  final Color color;
  const _StatusIcon({required this.status, required this.color});

  @override
  Widget build(BuildContext context) {
    Widget icon;
    switch (status) {
      case PlaybookExecutionStatus.running:
        icon = SizedBox(
          width: 18,
          height: 18,
          child: CircularProgressIndicator(strokeWidth: 2, color: color),
        );
        break;
      case PlaybookExecutionStatus.completed:
        icon = Icon(Icons.check_circle, size: 18, color: color);
        break;
      case PlaybookExecutionStatus.failed:
        icon = Icon(Icons.error, size: 18, color: color);
        break;
      case PlaybookExecutionStatus.escalated:
        icon = Icon(Icons.escalator_warning, size: 18, color: color);
        break;
      case PlaybookExecutionStatus.pending:
        icon = Icon(Icons.hourglass_empty, size: 18, color: color);
        break;
    }
    return icon;
  }
}

/// Status badge chip.
class _StatusBadge extends StatelessWidget {
  final PlaybookExecutionStatus status;
  const _StatusBadge({required this.status});

  @override
  Widget build(BuildContext context) {
    final (label, color) = switch (status) {
      PlaybookExecutionStatus.running => ('RUNNING', CyferxTheme.accentCyan),
      PlaybookExecutionStatus.completed =>
        ('COMPLETED', CyferxTheme.accentNeon),
      PlaybookExecutionStatus.failed =>
        ('FAILED', CyferxTheme.threatCritical),
      PlaybookExecutionStatus.escalated =>
        ('ESCALATED', CyferxTheme.accentPurple),
      PlaybookExecutionStatus.pending => ('PENDING', CyferxTheme.textMuted),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(4),
        color: color.withOpacity(0.12),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: status == PlaybookExecutionStatus.running
          ? Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 5,
                  height: 5,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: color,
                  ),
                )
                    .animate(onPlay: (c) => c.repeat(reverse: true))
                    .scaleXY(begin: 0.6, end: 1.2, duration: 600.ms),
                const SizedBox(width: 4),
                Text(
                  label,
                  style: TextStyle(
                    color: color,
                    fontSize: 8,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 0.5,
                  ),
                ),
              ],
            )
          : Text(
              label,
              style: TextStyle(
                color: color,
                fontSize: 8,
                fontWeight: FontWeight.w900,
                letterSpacing: 0.5,
              ),
            ),
    );
  }
}

/// Compact row for older executions in the history list.
class _CompactExecutionRow extends StatelessWidget {
  final PlaybookExecution execution;
  const _CompactExecutionRow({required this.execution});

  @override
  Widget build(BuildContext context) {
    final color = switch (execution.status) {
      PlaybookExecutionStatus.completed => CyferxTheme.accentNeon,
      PlaybookExecutionStatus.failed => CyferxTheme.threatCritical,
      PlaybookExecutionStatus.escalated => CyferxTheme.accentPurple,
      _ => CyferxTheme.textMuted,
    };

    return Container(
      margin: const EdgeInsets.only(bottom: 4),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(6),
        color: color.withOpacity(0.04),
        border: Border.all(color: CyferxTheme.borderSubtle),
      ),
      child: Row(
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: color,
            ),
          ),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              execution.triggerIp,
              style: GoogleFonts.robotoMono(
                color: CyferxTheme.textPrimary,
                fontSize: 10,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          Text(
            execution.actionTaken?.toUpperCase() ?? '',
            style: TextStyle(
              color: color,
              fontSize: 8,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.5,
            ),
          ),
          const SizedBox(width: 6),
          Text(
            '${execution.completedSteps}/${execution.stepResults.length}',
            style: GoogleFonts.robotoMono(
              color: CyferxTheme.textMuted,
              fontSize: 8,
            ),
          ),
        ],
      ),
    );
  }
}
