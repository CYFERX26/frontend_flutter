import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../models/network_log.dart';
import '../services/dashboard_provider.dart';
import '../theme/cyferx_theme.dart';
import 'ip_action_sheet.dart';

class LogFeedPanel extends StatefulWidget {
  const LogFeedPanel({super.key});

  @override
  State<LogFeedPanel> createState() => _LogFeedPanelState();
}

class _LogFeedPanelState extends State<LogFeedPanel> {
  final ScrollController _scrollCtrl = ScrollController();
  bool _autoScroll = true;
  String _filter = 'ALL';
  final _filters = ['ALL', 'CRITICAL', 'HIGH', 'MEDIUM', 'LOW', 'BENIGN'];

  @override
  void initState() {
    super.initState();
    _scrollCtrl.addListener(() {
      if (_scrollCtrl.position.pixels > 100) {
        if (_autoScroll) setState(() => _autoScroll = false);
      } else {
        if (!_autoScroll) setState(() => _autoScroll = true);
      }
    });
  }

  @override
  void dispose() {
    _scrollCtrl.dispose();
    super.dispose();
  }

  List<NetworkLogEntry> _applyFilter(List<NetworkLogEntry> logs) {
    if (_filter == 'ALL') return logs;
    return logs.where((l) {
      switch (_filter) {
        case 'CRITICAL':
          return l.threatLevel == ThreatLevel.critical;
        case 'HIGH':
          return l.threatLevel == ThreatLevel.high;
        case 'MEDIUM':
          return l.threatLevel == ThreatLevel.medium;
        case 'LOW':
          return l.threatLevel == ThreatLevel.low;
        case 'BENIGN':
          return l.threatLevel == ThreatLevel.benign;
        default:
          return true;
      }
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<DashboardProvider>(
      builder: (ctx, provider, _) {
        final filtered = _applyFilter(provider.logs);

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            _buildHeader(filtered.length, provider),

            // Filter chips
            _buildFilterRow(),

            // Log entries
            Expanded(
              child: filtered.isEmpty
                  ? _buildEmptyState()
                  : ListView.builder(
                      controller: _scrollCtrl,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 4),
                      itemCount: filtered.length,
                      itemBuilder: (ctx, i) {
                        final entry = filtered[i];
                        return _LogEntryCard(
                          key: ValueKey(entry.id),
                          entry: entry,
                          isNew: entry.isNew,
                          onTapIp: () => _showIpActions(ctx, entry),
                        );
                      },
                    ),
            ),

            // Auto scroll indicator
            if (!_autoScroll)
              _buildScrollToTopBanner(),
          ],
        );
      },
    );
  }

  Widget _buildHeader(int count, DashboardProvider provider) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 6),
      child: Row(
        children: [
          Icon(Icons.terminal, color: CyferxTheme.accentCyan, size: 16),
          const SizedBox(width: 8),
          Text(
            'LIVE NETWORK FEED',
            style: GoogleFonts.orbitron(
              color: CyferxTheme.textPrimary,
              fontSize: 12,
              letterSpacing: 2,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(4),
              color: CyferxTheme.accentCyan.withOpacity(0.1),
            ),
            child: Text(
              '$count entries',
              style: TextStyle(
                color: CyferxTheme.accentCyan,
                fontSize: 10,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const Spacer(),
          // Live indicator
          Row(
            children: [
              Container(
                width: 7,
                height: 7,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: CyferxTheme.accentNeon,
                  boxShadow: [
                    BoxShadow(
                      color: CyferxTheme.accentNeon.withOpacity(0.7),
                      blurRadius: 6,
                    ),
                  ],
                ),
              )
                  .animate(onPlay: (c) => c.repeat(reverse: true))
                  .scaleXY(begin: 0.7, end: 1.3, duration: 700.ms),
              const SizedBox(width: 5),
              Text(
                'LIVE',
                style: TextStyle(
                  color: CyferxTheme.accentNeon,
                  fontSize: 10,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 2,
                ),
              ),
            ],
          ),
          const SizedBox(width: 12),
          // Clear button
          GestureDetector(
            onTap: provider.clearLogs,
            child: Text(
              'CLEAR',
              style: TextStyle(
                color: CyferxTheme.textMuted,
                fontSize: 10,
                letterSpacing: 1,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterRow() {
    return SizedBox(
      height: 36,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        itemCount: _filters.length,
        itemBuilder: (ctx, i) {
          final f = _filters[i];
          final isSelected = _filter == f;
          final color = _filterColor(f);
          return GestureDetector(
            onTap: () => setState(() => _filter = f),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              margin: const EdgeInsets.only(right: 8, bottom: 4),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(20),
                color: isSelected ? color.withOpacity(0.15) : Colors.transparent,
                border: Border.all(
                  color: isSelected ? color : CyferxTheme.borderSubtle,
                  width: isSelected ? 1.5 : 1,
                ),
              ),
              child: Text(
                f,
                style: TextStyle(
                  color: isSelected ? color : CyferxTheme.textMuted,
                  fontSize: 10,
                  fontWeight:
                      isSelected ? FontWeight.w800 : FontWeight.w500,
                  letterSpacing: 1,
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Color _filterColor(String f) {
    switch (f) {
      case 'CRITICAL':
        return CyferxTheme.threatCritical;
      case 'HIGH':
        return CyferxTheme.threatHigh;
      case 'MEDIUM':
        return CyferxTheme.threatMedium;
      case 'LOW':
        return CyferxTheme.threatLow;
      case 'BENIGN':
        return CyferxTheme.accentNeon;
      default:
        return CyferxTheme.accentCyan;
    }
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.radar, color: CyferxTheme.textMuted, size: 48),
          const SizedBox(height: 12),
          Text(
            'Scanning network...',
            style: TextStyle(color: CyferxTheme.textMuted, fontSize: 14),
          ),
        ],
      ),
    );
  }

  Widget _buildScrollToTopBanner() {
    return GestureDetector(
      onTap: () {
        _scrollCtrl.animateTo(0,
            duration: const Duration(milliseconds: 400),
            curve: Curves.easeOut);
        setState(() => _autoScroll = true);
      },
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 8),
        color: CyferxTheme.accentCyan.withOpacity(0.1),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.arrow_upward,
                color: CyferxTheme.accentCyan, size: 14),
            const SizedBox(width: 6),
            Text(
              'New events above — tap to scroll',
              style:
                  TextStyle(color: CyferxTheme.accentCyan, fontSize: 11),
            ),
          ],
        ),
      ),
    );
  }

  void _showIpActions(BuildContext context, NetworkLogEntry entry) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) => IpActionSheet(entry: entry),
    );
  }
}

// ─── Individual log entry card ─────────────────────────────────────────────────
class _LogEntryCard extends StatelessWidget {
  final NetworkLogEntry entry;
  final bool isNew;
  final VoidCallback onTapIp;

  const _LogEntryCard({
    super.key,
    required this.entry,
    required this.isNew,
    required this.onTapIp,
  });

  @override
  Widget build(BuildContext context) {
    final color = entry.threatColor;
    final isCritical = entry.threatLevel == ThreatLevel.critical;
    final isHigh = entry.threatLevel == ThreatLevel.high;

    Widget card = Container(
      margin: const EdgeInsets.symmetric(vertical: 2),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(10),
        color: isCritical
            ? CyferxTheme.threatCritical.withOpacity(0.06)
            : isHigh
                ? CyferxTheme.threatHigh.withOpacity(0.04)
                : CyferxTheme.bgCard.withOpacity(0.7),
        border: Border.all(
          color: isCritical
              ? color.withOpacity(0.35)
              : isHigh
                  ? color.withOpacity(0.2)
                  : CyferxTheme.borderSubtle.withOpacity(0.5),
          width: isCritical ? 1.5 : 1,
        ),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(10),
          onTap: onTapIp,
          splashColor: color.withOpacity(0.1),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    // Threat badge
                    _ThreatBadge(level: entry.threatLevel, color: color),
                    const SizedBox(width: 8),

                    // Log type icon
                    Text(entry.logTypeIcon, style: const TextStyle(fontSize: 13)),
                    const SizedBox(width: 6),

                    // Attack type / message preview
                    Expanded(
                      child: Text(
                        entry.attackType ?? entry.message,
                        style: GoogleFonts.spaceGrotesk(
                          color: isCritical || isHigh
                              ? CyferxTheme.textPrimary
                              : CyferxTheme.textSecondary,
                          fontSize: 12,
                          fontWeight: isCritical
                              ? FontWeight.w700
                              : FontWeight.w500,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),

                    // Timestamp
                    Text(
                      DateFormat('HH:mm:ss').format(entry.timestamp),
                      style: GoogleFonts.robotoMono(
                        color: CyferxTheme.textMuted,
                        fontSize: 10,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    // Source IP (tappable)
                    GestureDetector(
                      onTap: onTapIp,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(4),
                          color: color.withOpacity(0.08),
                          border: Border.all(color: color.withOpacity(0.25)),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.wifi_tethering,
                                size: 10, color: color),
                            const SizedBox(width: 3),
                            Text(
                              entry.sourceIp,
                              style: GoogleFonts.robotoMono(
                                color: color,
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      child: Icon(Icons.arrow_forward,
                          size: 10, color: CyferxTheme.textMuted),
                    ),
                    Text(
                      entry.destIp,
                      style: GoogleFonts.robotoMono(
                        color: CyferxTheme.textMuted,
                        fontSize: 10,
                      ),
                    ),
                    if (entry.sourcePort != null) ...[
                      Text(
                        ':${entry.sourcePort}',
                        style: GoogleFonts.robotoMono(
                            color: CyferxTheme.textMuted, fontSize: 9),
                      ),
                    ],
                    const Spacer(),
                    // Protocol badge
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 5, vertical: 1),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(3),
                        color: CyferxTheme.accentBlue.withOpacity(0.1),
                      ),
                      child: Text(
                        entry.protocol,
                        style: TextStyle(
                          color: CyferxTheme.accentBlue,
                          fontSize: 9,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    if (entry.confidence != null) ...[
                      const SizedBox(width: 6),
                      Text(
                        '${(entry.confidence! * 100).toStringAsFixed(0)}%',
                        style: TextStyle(
                          color: color.withOpacity(0.8),
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ],
                ),
                // Extra detail for critical/high
                if ((isCritical || isHigh) && entry.message.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(
                      entry.message,
                      style: TextStyle(
                        color: CyferxTheme.textMuted,
                        fontSize: 10,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );

    if (isNew) {
      return card
          .animate()
          .fadeIn(duration: 300.ms)
          .slideX(begin: -0.05, end: 0, duration: 300.ms)
          .then()
          .shimmer(
            duration: 800.ms,
            color: color.withOpacity(0.08),
          );
    }
    return card;
  }
}

class _ThreatBadge extends StatelessWidget {
  final ThreatLevel level;
  final Color color;
  const _ThreatBadge({required this.level, required this.color});

  @override
  Widget build(BuildContext context) {
    final label = level == ThreatLevel.critical
        ? '● CRIT'
        : level == ThreatLevel.high
            ? '● HIGH'
            : level == ThreatLevel.medium
                ? '◐ MED'
                : level == ThreatLevel.low
                    ? '○ LOW'
                    : level == ThreatLevel.benign
                        ? '✓ OK'
                        : '· INFO';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(4),
        color: color.withOpacity(0.15),
      ),
      child: Text(
        label,
        style: GoogleFonts.robotoMono(
          color: color,
          fontSize: 9,
          fontWeight: FontWeight.w800,
          letterSpacing: 0.5,
        ),
      ),
    );
  }
}
