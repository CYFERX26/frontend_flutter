import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../models/network_log.dart';
import '../services/notification_service.dart';
import '../services/dashboard_provider.dart';
import '../theme/cyferx_theme.dart';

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

class _ThreatBanner extends StatefulWidget {
  final ThreatNotification notif;
  const _ThreatBanner({required this.notif});

  @override
  State<_ThreatBanner> createState() => _ThreatBannerState();
}

class _ThreatBannerState extends State<_ThreatBanner> {
  int _selectedDuration = 15;

  Color get _color => widget.notif.severity == ThreatLevel.critical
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
              crossAxisAlignment: CrossAxisAlignment.start,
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
                        widget.notif.attackType,
                        style: GoogleFonts.spaceGrotesk(
                          color: CyferxTheme.textPrimary,
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        'Source: ${widget.notif.sourceIp}',
                        style: GoogleFonts.robotoMono(
                          color: _color.withOpacity(0.8),
                          fontSize: 11,
                        ),
                      ),
                      const SizedBox(height: 8),
                      
                      // Ban Controls
                      Row(
                        children: [
                          // Duration Dropdown
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 0),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(6),
                              color: CyferxTheme.bgDeep,
                              border: Border.all(color: CyferxTheme.borderSubtle),
                            ),
                            child: DropdownButton<int>(
                              value: _selectedDuration,
                              dropdownColor: CyferxTheme.bgCard,
                              underline: const SizedBox(),
                              style: TextStyle(
                                color: CyferxTheme.textPrimary, 
                                fontSize: 12,
                                fontWeight: FontWeight.bold
                              ),
                              items: const [
                                DropdownMenuItem(value: 15, child: Text('15 Mins')),
                                DropdownMenuItem(value: 60, child: Text('1 Hour')),
                                DropdownMenuItem(value: 360, child: Text('6 Hours')),
                                DropdownMenuItem(value: 1440, child: Text('24 Hours')),
                                DropdownMenuItem(value: -1, child: Text('Permanent')),
                              ],
                              onChanged: (val) {
                                if (val != null) setState(() => _selectedDuration = val);
                              },
                              icon: Icon(Icons.arrow_drop_down, color: CyferxTheme.textMuted, size: 16),
                            ),
                          ),
                          const SizedBox(width: 8),
                          
                          // Ban Button
                          Expanded(
                            child: _ActionBtn(
                              label: 'BAN',
                              color: CyferxTheme.threatCritical,
                              onTap: () {
                                final provider = Provider.of<DashboardProvider>(context, listen: false);
                                provider.sendBlockIp(widget.notif.sourceIp, _selectedDuration);
                                NotificationService.instance.dismissNotification(widget.notif.id);
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text('Banned ${widget.notif.sourceIp} for ${_selectedDuration == -1 ? "permanently" : "$_selectedDuration mins"}'),
                                    backgroundColor: CyferxTheme.threatCritical,
                                    duration: const Duration(seconds: 2),
                                  ),
                                );
                              },
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
        
                const SizedBox(width: 12),
                
                // Dismiss Button (Right side)
                Column(
                  mainAxisAlignment: MainAxisAlignment.start,
                  children: [
                    _ActionBtn(
                      label: 'DISMISS',
                      color: CyferxTheme.textMuted,
                      onTap: () =>
                          NotificationService.instance
                              .dismissNotification(widget.notif.id),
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
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        alignment: Alignment.center,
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
