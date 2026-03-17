import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../models/network_log.dart';
import '../services/dashboard_provider.dart';
import '../services/notification_service.dart';
import '../theme/cyferx_theme.dart';
import 'soar_execution_log.dart';

class SidePanelWidget extends StatelessWidget {
  const SidePanelWidget({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<DashboardProvider>(
      builder: (ctx, provider, _) {
        return Container(
          color: CyferxTheme.bgCard,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Panel header
              Container(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                decoration: BoxDecoration(
                  border: Border(
                    bottom: BorderSide(color: CyferxTheme.borderSubtle),
                  ),
                ),
                child: Text(
                  'THREAT INTEL',
                  style: GoogleFonts.orbitron(
                    color: CyferxTheme.textPrimary,
                    fontSize: 11,
                    letterSpacing: 2,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),

              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Threat breakdown bars
                      _SectionLabel('SEVERITY BREAKDOWN'),
                      const SizedBox(height: 8),
                      _ThreatBreakdownBars(breakdown: provider.threatBreakdown),
                      const SizedBox(height: 20),

                      // Manual mode demo trigger
                      _SectionLabel('MANUAL MODE TEST'),
                      const SizedBox(height: 8),
                      _ManualModeTestCard(provider: provider),
                      const SizedBox(height: 20),

                      // AI model info
                      _SectionLabel('AI ENGINE STATUS'),
                      const SizedBox(height: 8),
                      _AiStatusCard(isAiMode: provider.isAiMode),
                      const SizedBox(height: 20),

                      // SOAR Playbooks section
                      _SectionLabel('SOAR PLAYBOOKS'),
                      const SizedBox(height: 8),
                      _SoarStatusCard(
                        playbookCount: provider.soarPlaybookCount,
                        executionCount: provider.soarExecutionsCount,
                        activeCount: provider.soarActiveExecutions,
                      ),
                      const SizedBox(height: 12),
                      const SoarExecutionLog(),
                      const SizedBox(height: 20),

                      // Recent blocked IPs
                      _SectionLabel('RECENTLY BLOCKED'),
                      const SizedBox(height: 8),
                      _RecentBlockedList(logs: provider.logs),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _SectionLabel extends StatelessWidget {
  final String label;
  const _SectionLabel(this.label);

  @override
  Widget build(BuildContext context) {
    return Text(
      label,
      style: GoogleFonts.orbitron(
        color: CyferxTheme.textMuted,
        fontSize: 9,
        letterSpacing: 1.5,
        fontWeight: FontWeight.w600,
      ),
    );
  }
}

class _ThreatBreakdownBars extends StatelessWidget {
  final Map<ThreatLevel, int> breakdown;
  const _ThreatBreakdownBars({required this.breakdown});

  @override
  Widget build(BuildContext context) {
    final total = breakdown.values.fold(0, (a, b) => a + b);
    if (total == 0) {
      return Text('No data yet',
          style: TextStyle(color: CyferxTheme.textMuted, fontSize: 11));
    }

    final entries = [
      (ThreatLevel.critical, 'Critical', CyferxTheme.threatCritical),
      (ThreatLevel.high, 'High', CyferxTheme.threatHigh),
      (ThreatLevel.medium, 'Medium', CyferxTheme.threatMedium),
      (ThreatLevel.low, 'Low', CyferxTheme.threatLow),
      (ThreatLevel.benign, 'Benign', CyferxTheme.accentNeon),
    ];

    return Column(
      children: entries.map((e) {
        final count = breakdown[e.$1] ?? 0;
        final pct = total > 0 ? count / total : 0.0;
        return _Bar(
          label: e.$2,
          count: count,
          pct: pct,
          color: e.$3,
        );
      }).toList(),
    );
  }
}

class _Bar extends StatelessWidget {
  final String label;
  final int count;
  final double pct;
  final Color color;
  const _Bar(
      {required this.label,
      required this.count,
      required this.pct,
      required this.color});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(label,
                  style: TextStyle(
                      color: CyferxTheme.textSecondary, fontSize: 10)),
              const Spacer(),
              Text(
                count.toString(),
                style: TextStyle(
                    color: color, fontSize: 10, fontWeight: FontWeight.w700),
              ),
            ],
          ),
          const SizedBox(height: 4),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: pct,
              backgroundColor: color.withOpacity(0.1),
              valueColor: AlwaysStoppedAnimation(color),
              minHeight: 6,
            ),
          ),
        ],
      ),
    );
  }
}

class _ManualModeTestCard extends StatelessWidget {
  final DashboardProvider provider;
  const _ManualModeTestCard({required this.provider});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(10),
        color: CyferxTheme.accentPurple.withOpacity(0.05),
        border: Border.all(color: CyferxTheme.accentPurple.withOpacity(0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Simulate FCM alert for manual mode',
            style: TextStyle(
                color: CyferxTheme.textSecondary, fontSize: 10),
          ),
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: CyferxTheme.accentPurple,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 8),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8)),
                elevation: 0,
              ),
              onPressed: () {
                if (!provider.isAiMode) {
                  NotificationService.instance.simulateManualModeAlert(
                    sourceIp: '185.220.101.${(DateTime.now().second % 254) + 1}',
                    attackType: 'Brute Force SSH',
                    severity: ThreatLevel.critical,
                    confidence: 0.96,
                  );
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('FCM alert simulated!'),
                      backgroundColor: CyferxTheme.accentPurple,
                      duration: Duration(seconds: 2),
                    ),
                  );
                } else {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Switch to Manual mode first'),
                      backgroundColor: CyferxTheme.textMuted,
                      duration: Duration(seconds: 2),
                    ),
                  );
                }
              },
              child: Text(
                'SEND TEST ALERT',
                style: GoogleFonts.orbitron(
                  fontSize: 10,
                  letterSpacing: 1,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _AiStatusCard extends StatelessWidget {
  final bool isAiMode;
  const _AiStatusCard({required this.isAiMode});

  @override
  Widget build(BuildContext context) {
    final models = [
      ('XGBoost', 'Supervised', CyferxTheme.accentCyan, isAiMode),
      ('Isolation Forest', 'Unsupervised', CyferxTheme.accentBlue, isAiMode),
      ('SHAP XAI', 'Explainability', CyferxTheme.accentPurple, true),
    ];

    return Column(
      children: models
          .map((m) => _ModelStatusRow(
                name: m.$1,
                type: m.$2,
                color: m.$3,
                active: m.$4,
              ))
          .toList(),
    );
  }
}

class _ModelStatusRow extends StatelessWidget {
  final String name;
  final String type;
  final Color color;
  final bool active;
  const _ModelStatusRow({
    required this.name,
    required this.type,
    required this.color,
    required this.active,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: active ? color : CyferxTheme.textMuted,
              boxShadow: active
                  ? [
                      BoxShadow(
                          color: color.withOpacity(0.5), blurRadius: 4)
                    ]
                  : null,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              name,
              style: TextStyle(
                  color: active
                      ? CyferxTheme.textPrimary
                      : CyferxTheme.textMuted,
                  fontSize: 11,
                  fontWeight: FontWeight.w600),
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(4),
              color: color.withOpacity(0.08),
            ),
            child: Text(
              type,
              style: TextStyle(color: color, fontSize: 9),
            ),
          ),
        ],
      ),
    );
  }
}

class _RecentBlockedList extends StatelessWidget {
  final List<NetworkLogEntry> logs;
  const _RecentBlockedList({required this.logs});

  @override
  Widget build(BuildContext context) {
    final blocked = logs
        .where((l) =>
            l.logType == LogType.blocked ||
            l.threatLevel == ThreatLevel.critical)
        .take(5)
        .toList();

    if (blocked.isEmpty) {
      return Text('No blocked IPs yet',
          style: TextStyle(color: CyferxTheme.textMuted, fontSize: 11));
    }

    return Column(
      children: blocked
          .map(
            (e) => Container(
              margin: const EdgeInsets.only(bottom: 6),
              padding:
                  const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(8),
                color: e.threatColor.withOpacity(0.06),
                border:
                    Border.all(color: e.threatColor.withOpacity(0.2)),
              ),
              child: Row(
                children: [
                  Icon(Icons.block,
                      size: 12, color: e.threatColor),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      e.sourceIp,
                      style: GoogleFonts.robotoMono(
                        color: e.threatColor,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  Text(
                    e.attackType ?? 'Attack',
                    style: TextStyle(
                        color: CyferxTheme.textMuted, fontSize: 9),
                  ),
                ],
              ),
            ),
          )
          .toList(),
    );
  }
}

class _SoarStatusCard extends StatelessWidget {
  final int playbookCount;
  final int executionCount;
  final int activeCount;
  const _SoarStatusCard({
    required this.playbookCount,
    required this.executionCount,
    required this.activeCount,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(8),
        color: CyferxTheme.accentCyan.withOpacity(0.04),
        border: Border.all(color: CyferxTheme.accentCyan.withOpacity(0.15)),
      ),
      child: Row(
        children: [
          _SoarStat('Loaded', '$playbookCount', CyferxTheme.accentCyan),
          const SizedBox(width: 12),
          _SoarStat('Executed', '$executionCount', CyferxTheme.accentNeon),
          const SizedBox(width: 12),
          _SoarStat('Active', '$activeCount',
              activeCount > 0 ? CyferxTheme.accentCyan : CyferxTheme.textMuted),
        ],
      ),
    );
  }
}

class _SoarStat extends StatelessWidget {
  final String label;
  final String value;
  final Color color;
  const _SoarStat(this.label, this.value, this.color);

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        children: [
          Text(
            value,
            style: GoogleFonts.orbitron(
              color: color,
              fontSize: 16,
              fontWeight: FontWeight.w900,
            ),
          ),
          Text(
            label,
            style: TextStyle(color: CyferxTheme.textMuted, fontSize: 9),
          ),
        ],
      ),
    );
  }
}
