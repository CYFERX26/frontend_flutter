import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../services/dashboard_provider.dart';
import '../theme/cyferx_theme.dart';

class StatCardsRow extends StatelessWidget {
  const StatCardsRow({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<DashboardProvider>(
      builder: (context, p, _) {
        final screenWidth = MediaQuery.of(context).size.width;
        final isWide = screenWidth > 600;

        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          child: isWide
              ? Row(
                  children: [
                    Expanded(
                      child: _StatCard(
                        label: 'TOTAL EVENTS',
                        value: _format(p.totalEvents),
                        icon: Icons.bar_chart,
                        color: CyferxTheme.accentCyan,
                        trend: '+${p.packetsPerSec}/s',
                      ).animate().fadeIn(delay: 0.ms).slideY(begin: -0.2),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _StatCard(
                        label: 'BLOCKED',
                        value: _format(p.blockedThreats),
                        icon: Icons.shield_outlined,
                        color: CyferxTheme.accentNeon,
                        trend: 'Protected',
                      ).animate().fadeIn(delay: 100.ms).slideY(begin: -0.2),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _StatCard(
                        label: 'CRITICAL ALERTS',
                        value: _format(p.criticalAlerts),
                        icon: Icons.warning_amber_rounded,
                        color: CyferxTheme.threatCritical,
                        trend: 'High Priority',
                        glow: p.criticalAlerts > 0,
                      ).animate().fadeIn(delay: 200.ms).slideY(begin: -0.2),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _StatCard(
                        label: 'PKT/SEC',
                        value: _format(p.packetsPerSec),
                        icon: Icons.network_check,
                        color: CyferxTheme.accentBlue,
                        trend: 'Live',
                      ).animate().fadeIn(delay: 300.ms).slideY(begin: -0.2),
                    ),
                  ],
                )
              : SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      _StatCard(
                        label: 'EVENTS',
                        value: _format(p.totalEvents),
                        icon: Icons.bar_chart,
                        color: CyferxTheme.accentCyan,
                        compact: true,
                      ),
                      const SizedBox(width: 10),
                      _StatCard(
                        label: 'BLOCKED',
                        value: _format(p.blockedThreats),
                        icon: Icons.shield_outlined,
                        color: CyferxTheme.accentNeon,
                        compact: true,
                      ),
                      const SizedBox(width: 10),
                      _StatCard(
                        label: 'CRITICAL',
                        value: _format(p.criticalAlerts),
                        icon: Icons.warning_amber_rounded,
                        color: CyferxTheme.threatCritical,
                        glow: p.criticalAlerts > 0,
                        compact: true,
                      ),
                      const SizedBox(width: 10),
                      _StatCard(
                        label: 'PKT/S',
                        value: _format(p.packetsPerSec),
                        icon: Icons.network_check,
                        color: CyferxTheme.accentBlue,
                        compact: true,
                      ),
                    ],
                  ),
                ),
        );
      },
    );
  }

  String _format(int v) {
    if (v >= 1000000) return '${(v / 1000000).toStringAsFixed(1)}M';
    if (v >= 1000) return '${(v / 1000).toStringAsFixed(1)}K';
    return v.toString();
  }
}

class _StatCard extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color color;
  final String? trend;
  final bool glow;
  final bool compact;

  const _StatCard({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
    this.trend,
    this.glow = false,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    Widget card = Container(
      width: compact ? 130 : null,
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 12 : 16,
        vertical: compact ? 10 : 14,
      ),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [CyferxTheme.bgCard, CyferxTheme.bgDeep],
        ),
        border: Border.all(
          color: glow ? color.withOpacity(0.5) : CyferxTheme.borderSubtle,
          width: glow ? 1.5 : 1,
        ),
        boxShadow: glow
            ? [
                BoxShadow(
                  color: color.withOpacity(0.2),
                  blurRadius: 16,
                  spreadRadius: -2,
                ),
              ]
            : null,
      ),
      child: compact
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, color: color, size: 18),
                const SizedBox(height: 6),
                Text(
                  value,
                  style: GoogleFonts.orbitron(
                    color: CyferxTheme.textPrimary,
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  label,
                  style: GoogleFonts.spaceGrotesk(
                    color: CyferxTheme.textMuted,
                    fontSize: 10,
                    letterSpacing: 1,
                  ),
                ),
              ],
            )
          : Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(10),
                    color: color.withOpacity(0.1),
                  ),
                  child: Icon(icon, color: color, size: 20),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        value,
                        style: GoogleFonts.orbitron(
                          color: CyferxTheme.textPrimary,
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              label,
                              style: GoogleFonts.spaceGrotesk(
                                color: CyferxTheme.textMuted,
                                fontSize: 10,
                                letterSpacing: 1.5,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          if (trend != null) ...[
                            const SizedBox(width: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 5, vertical: 2),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(4),
                                color: color.withOpacity(0.1),
                              ),
                              child: Text(
                                trend!,
                                style: TextStyle(
                                  color: color,
                                  fontSize: 9,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
    );

    if (glow) {
      return card
          .animate(onPlay: (c) => c.repeat(reverse: true))
          .shimmer(duration: 2.seconds, color: color.withOpacity(0.1));
    }
    return card;
  }
}
