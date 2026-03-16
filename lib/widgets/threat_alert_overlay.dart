import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_fonts/google_fonts.dart';
import '../models/network_log.dart';
import '../services/notification_service.dart';
import '../theme/cyferx_theme.dart';
import 'ip_action_sheet.dart';

class ThreatAlertOverlay extends StatelessWidget {
  final List<ThreatNotification> notifications;
  const ThreatAlertOverlay({super.key, required this.notifications});

  @override
  Widget build(BuildContext context) {
    if (notifications.isEmpty) return const SizedBox.shrink();

    // Show the most recent critical alert as a banner
    final notif = notifications.first;

    return Positioned(
      top: 0,
      left: 0,
      right: 0,
      child: _ThreatBanner(notif: notif),
    );
  }
}

class _ThreatBanner extends StatelessWidget {
  final ThreatNotification notif;
  const _ThreatBanner({required this.notif});

  Color get _color => notif.severity == ThreatLevel.critical
      ? CyferxTheme.threatCritical
      : CyferxTheme.threatHigh;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: SafeArea(
        child: Container(
          margin: const EdgeInsets.fromLTRB(12, 8, 12, 0),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            color: CyferxTheme.bgCard,
            border: Border.all(color: _color.withOpacity(0.7), width: 1.5),
            boxShadow: [
              BoxShadow(
                color: _color.withOpacity(0.3),
                blurRadius: 24,
                spreadRadius: -2,
              ),
            ],
          ),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                // Pulsing warning icon
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: _color.withOpacity(0.15),
                  ),
                  child: Icon(Icons.warning_amber_rounded,
                      color: _color, size: 24),
                )
                    .animate(onPlay: (c) => c.repeat(reverse: true))
                    .scaleXY(begin: 0.9, end: 1.1, duration: 600.ms),
        
                const SizedBox(width: 12),
        
                // Content
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        children: [
                          Text(
                            '⚠ MANUAL ACTION REQUIRED',
                            style: GoogleFonts.orbitron(
                              color: _color,
                              fontSize: 10,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 1.5,
                            ),
                          ),
                          const SizedBox(width: 8),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        notif.attackType,
                        style: GoogleFonts.spaceGrotesk(
                          color: CyferxTheme.textPrimary,
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        'Source: ${notif.sourceIp}',
                        style: GoogleFonts.robotoMono(
                          color: _color.withOpacity(0.8),
                          fontSize: 11,
                        ),
                      ),
                      SizedBox(height: 4),
                      Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 5, vertical: 1),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(3),
                              color: _color.withOpacity(0.1),
                            ),
                            child: Text(
                              '${(notif.confidence * 100).toStringAsFixed(0)}% CONF',
                              style: TextStyle(
                                color: _color,
                                fontSize: 9,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          )
                    ],
                  ),
                ),
        
                // Action buttons
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // const SizedBox(height: 4),
                    _ActionBtn(
                      label: 'RESPOND',
                      color: _color,
                      onTap: () => _openResponse(context, notif),
                    ),
                    const SizedBox(height: 6),
                    _ActionBtn(
                      label: 'DISMISS',
                      color: CyferxTheme.textMuted,
                      onTap: () =>
                          NotificationService.instance
                              .dismissNotification(notif.id),
                      outlined: true,
                    ),
                  ],
                ),
              ],
            ),
          ),
        )
            .animate()
            .slideY(begin: -1, end: 0, duration: 400.ms, curve: Curves.easeOut)
            .then()
            .shimmer(
              duration: 1.5.seconds,
              color: _color.withOpacity(0.08),
            ),
      ),
    );
  }

  void _openResponse(BuildContext context, ThreatNotification notif) {
    // Build a fake NetworkLogEntry for the action sheet
    final fakeEntry = NetworkLogEntry(
      id: notif.id,
      timestamp: notif.timestamp,
      sourceIp: notif.sourceIp,
      destIp: '0.0.0.0',
      protocol: 'TCP',
      threatLevel: notif.severity,
      logType: LogType.attack,
      message: notif.message,
      attackType: notif.attackType,
      confidence: notif.confidence,
    );

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) => IpActionSheet(entry: fakeEntry),
    );
  }
}

class _ActionBtn extends StatelessWidget {
  final String label;
  final Color color;
  final VoidCallback onTap;
  final bool outlined;

  const _ActionBtn({
    required this.label,
    required this.color,
    required this.onTap,
    this.outlined = false,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(6),
          color: outlined ? Colors.transparent : color.withOpacity(0.15),
          border: Border.all(
            color: outlined ? color.withOpacity(0.3) : color.withOpacity(0.5),
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: color,
            fontSize: 10,
            fontWeight: FontWeight.w800,
            letterSpacing: 1,
          ),
        ),
      ),
    );
  }
}
