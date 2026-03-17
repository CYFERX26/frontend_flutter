import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_fonts/google_fonts.dart';
import '../models/network_log.dart';
import '../theme/cyferx_theme.dart';

/// A premium dark-themed card that displays a relay_brain alert
/// with full SHAP forensics breakdown.
class AlertCard extends StatelessWidget {
  final NetworkLogEntry entry;

  const AlertCard({super.key, required this.entry});

  @override
  Widget build(BuildContext context) {
    final isCritical = entry.threatLevel == ThreatLevel.critical ||
        entry.isPotentialZeroDay;
    final accentColor =
        isCritical ? CyferxTheme.threatCritical : CyferxTheme.threatHigh;
    final icon =
        isCritical ? Icons.warning_amber_rounded : Icons.shield_outlined;

    final confidence = entry.confidence != null
        ? (entry.confidence! * 100).toStringAsFixed(1)
        : '—';

    final List<Map<String, dynamic>> explanations = entry.shapExplanation ?? [];

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        color: accentColor.withOpacity(0.06),
        border: Border.all(color: accentColor.withOpacity(0.4), width: 1.5),
        boxShadow: [
          BoxShadow(
            color: accentColor.withOpacity(0.15),
            blurRadius: 16,
            spreadRadius: -4,
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Top Row: Icon, IP, Severity Badge, Confidence ──
            Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: accentColor.withOpacity(0.15),
                  ),
                  child: Icon(icon, color: accentColor, size: 20),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        entry.sourceIp,
                        style: GoogleFonts.robotoMono(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: CyferxTheme.textPrimary,
                        ),
                      ),
                      if (entry.attackType != null)
                        Text(
                          entry.attackType!,
                          style: GoogleFonts.spaceGrotesk(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: accentColor,
                            letterSpacing: 0.5,
                          ),
                        ),
                    ],
                  ),
                ),
                // Severity badge
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: accentColor.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(color: accentColor.withOpacity(0.5)),
                  ),
                  child: Text(
                    entry.threatLabel,
                    style: GoogleFonts.orbitron(
                      color: accentColor,
                      fontSize: 9,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 1,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                // Confidence pill
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: accentColor,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    '$confidence%',
                    style: GoogleFonts.spaceGrotesk(
                      color: CyferxTheme.bgDeep,
                      fontWeight: FontWeight.w800,
                      fontSize: 11,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),

            // ── Detection Source ──
            if (entry.detectionSource != null)
              Row(
                children: [
                  Icon(Icons.memory, size: 13, color: CyferxTheme.accentCyan),
                  const SizedBox(width: 5),
                  Text(
                    'Engine: ${entry.detectionSource}',
                    style: GoogleFonts.spaceGrotesk(
                      fontSize: 11,
                      color: CyferxTheme.textSecondary,
                      fontStyle: FontStyle.italic,
                    ),
                  ),
                ],
              ),

            // ── Zero-Day Badge ──
            if (entry.isPotentialZeroDay) ...[
              const SizedBox(height: 6),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(6),
                  gradient: const LinearGradient(
                    colors: [Color(0xFFFF2D55), Color(0xFFFF6B35)],
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.new_releases, size: 12, color: Colors.white),
                    const SizedBox(width: 4),
                    Text(
                      'POTENTIAL ZERO-DAY',
                      style: GoogleFonts.orbitron(
                        color: Colors.white,
                        fontSize: 8,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 1,
                      ),
                    ),
                  ],
                ),
              ),
            ],

            // ── Divider ──
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: Container(
                height: 1,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      accentColor.withOpacity(0.3),
                      Colors.transparent,
                    ],
                  ),
                ),
              ),
            ),

            // ── SHAP Forensics Section ──
            if (explanations.isNotEmpty) ...[
              Row(
                children: [
                  Icon(Icons.analytics_outlined,
                      size: 14, color: CyferxTheme.accentPurple),
                  const SizedBox(width: 5),
                  Text(
                    'THREAT FORENSICS (XAI)',
                    style: GoogleFonts.orbitron(
                      fontSize: 9,
                      fontWeight: FontWeight.w700,
                      color: CyferxTheme.accentPurple,
                      letterSpacing: 1.5,
                    ),
                  ),
                  const Spacer(),
                  Text(
                    '${explanations.length} features',
                    style: TextStyle(
                      color: CyferxTheme.textMuted,
                      fontSize: 9,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              // Feature chips
              Wrap(
                spacing: 6.0,
                runSpacing: 6.0,
                children: explanations.map((exp) {
                  final isPositive = exp['direction'] == 'positive';
                  final chipColor = isPositive
                      ? CyferxTheme.threatHigh
                      : CyferxTheme.accentCyan;
                  final arrow = isPositive ? '↑' : '↓';
                  final pct = exp['contribution_pct'];
                  final pctStr =
                      pct != null ? ' (${pct}%)' : '';

                  return Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 8, vertical: 5),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(8),
                      color: chipColor.withOpacity(0.08),
                      border:
                          Border.all(color: chipColor.withOpacity(0.25)),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          arrow,
                          style: TextStyle(
                            color: chipColor,
                            fontSize: 12,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        const SizedBox(width: 4),
                        Text(
                          '${exp['feature']}',
                          style: GoogleFonts.spaceGrotesk(
                            color: CyferxTheme.textPrimary,
                            fontSize: 10,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        Text(
                          ': ${exp['feature_value']}$pctStr',
                          style: GoogleFonts.robotoMono(
                            color: CyferxTheme.textSecondary,
                            fontSize: 9,
                          ),
                        ),
                      ],
                    ),
                  );
                }).toList(),
              ),
            ] else ...[
              // No SHAP data
              Row(
                children: [
                  Icon(Icons.info_outline,
                      size: 13, color: CyferxTheme.textMuted),
                  const SizedBox(width: 5),
                  Text(
                    'No SHAP forensics available',
                    style: TextStyle(
                      color: CyferxTheme.textMuted,
                      fontSize: 10,
                      fontStyle: FontStyle.italic,
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}
