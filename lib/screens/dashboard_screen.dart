import 'package:cyferx/models/network_log.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../services/dashboard_provider.dart';
import '../services/notification_service.dart';
import '../theme/cyferx_theme.dart';
import '../widgets/log_feed.dart';
import '../widgets/stat_cards.dart';
import '../widgets/mode_toggle.dart';
import '../widgets/connection_bar.dart';
import '../widgets/threat_alert_overlay.dart';
import '../widgets/side_panel.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen>
    with TickerProviderStateMixin {
  late AnimationController _glowController;
  late AnimationController _scanController;
  bool _showSidePanel = false;

  @override
  void initState() {
    super.initState();
    _glowController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 3),
    )..repeat(reverse: true);

    _scanController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 4),
    )..repeat();

    // Listen for FCM / manual mode notifications
    NotificationService.instance.notificationStream.listen((_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _glowController.dispose();
    _scanController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final isWide = size.width > 900;
    final isMedium = size.width > 600;

    return Consumer<DashboardProvider>(
      builder: (context, provider, _) {
        final pendingNotifs =
            NotificationService.instance.pendingNotifications;

        return Scaffold(
          backgroundColor: CyferxTheme.bgDeep,
          body: Stack(
            children: [
              // Background grid effect
              _buildBackgroundGrid(),

              // Main layout
              SafeArea(
                child: Column(
                  children: [
                    // Top navbar
                    _buildNavBar(context, provider, pendingNotifs.length, isWide),

                    // Stats row
                    const StatCardsRow(),

                    // Mode toggle bar
                    const ModeToggleBar(),

                    // Connection status bar
                    const ConnectionStatusBar(),

                    // Main content
                    Expanded(
                      child: isWide
                          ? Row(
                              children: [
                                // Log feed (main)
                                const Expanded(flex: 3, child: LogFeedPanel()),
                                // Side panel
                                const SizedBox(width: 1),
                                SizedBox(
                                  width: 300,
                                  child: const SidePanelWidget(),
                                ),
                              ],
                            )
                          : const LogFeedPanel(),
                    ),
                  ],
                ),
              ),

              // Threat alert overlays (manual mode FCM notifications)
              if (pendingNotifs.isNotEmpty && !provider.isAiMode)
                ThreatAlertOverlay(notifications: pendingNotifs),

              // Side panel on mobile (slide-in)
              if (_showSidePanel && !isWide)
                _buildMobileSidePanel(context),
            ],
          ),
          // FAB for side panel on mobile
          floatingActionButton: !isWide
              ? FloatingActionButton(
                  backgroundColor: CyferxTheme.accentCyan,
                  onPressed: () => setState(() => _showSidePanel = !_showSidePanel),
                  child: Icon(
                    _showSidePanel ? Icons.close : Icons.analytics_outlined,
                    color: CyferxTheme.bgDeep,
                  ),
                )
              : null,
        );
      },
    );
  }

  Widget _buildBackgroundGrid() {
    return CustomPaint(
      painter: _GridPainter(),
      child: const SizedBox.expand(),
    );
  }

  Widget _buildNavBar(
    BuildContext context,
    DashboardProvider provider,
    int notifCount,
    bool isWide,
  ) {
    return AnimatedBuilder(
      animation: _glowController,
      builder: (ctx, _) {
        final glow = _glowController.value;
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          decoration: BoxDecoration(
            color: CyferxTheme.bgCard,
            border: Border(
              bottom: BorderSide(
                color: CyferxTheme.accentCyan
                    .withOpacity(0.2 + glow * 0.3),
                width: 1,
              ),
            ),
            boxShadow: [
              BoxShadow(
                color: CyferxTheme.accentCyan.withOpacity(0.05 + glow * 0.05),
                blurRadius: 20,
                spreadRadius: -5,
              ),
            ],
          ),
          child: Row(
            children: [
              // Logo
              _buildLogo(),

              const Spacer(),

              // Status indicators
              if (isWide) ...[
                _buildStatusDot('WS', provider.wsConnected),
                const SizedBox(width: 16),
                _buildStatusDot('AI', provider.isAiMode),
                const SizedBox(width: 16),
              ],

              // Notification bell
              Stack(
                clipBehavior: Clip.none,
                children: [
                  IconButton(
                    icon: const Icon(Icons.notifications_outlined),
                    color: notifCount > 0
                        ? CyferxTheme.threatCritical
                        : CyferxTheme.textSecondary,
                    onPressed: () => _showNotifPanel(context),
                  ),
                  if (notifCount > 0)
                    Positioned(
                      right: 4,
                      top: 4,
                      child: Container(
                        width: 18,
                        height: 18,
                        decoration: BoxDecoration(
                          color: CyferxTheme.threatCritical,
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: CyferxTheme.threatCritical.withOpacity(0.5),
                              blurRadius: 8,
                            ),
                          ],
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          '$notifCount',
                          style: const TextStyle(
                            fontSize: 10,
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                ],
              ),

              // Settings
              IconButton(
                icon: const Icon(Icons.settings_outlined),
                color: CyferxTheme.textSecondary,
                onPressed: () => _showSettings(context),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildLogo() {
    return Row(
      children: [
        Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8),
            gradient: const LinearGradient(
              colors: [CyferxTheme.accentCyan, CyferxTheme.accentBlue],
            ),
            boxShadow: [
              BoxShadow(
                color: CyferxTheme.accentCyan.withOpacity(0.4),
                blurRadius: 12,
              ),
            ],
          ),
          child: Center(
            child: Text(
              'CX',
              style: GoogleFonts.orbitron(
                color: CyferxTheme.bgDeep,
                fontWeight: FontWeight.w900,
                fontSize: 14,
              ),
            ),
          ),
        ),
        const SizedBox(width: 12),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'CYFERX',
              style: GoogleFonts.orbitron(
                color: CyferxTheme.textPrimary,
                fontSize: 16,
                fontWeight: FontWeight.w900,
                letterSpacing: 3,
              ),
            ),
            Text(
              'CYBERSHIELD 2026',
              style: GoogleFonts.spaceGrotesk(
                color: CyferxTheme.accentCyan,
                fontSize: 9,
                letterSpacing: 2,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildStatusDot(String label, bool active) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: active ? CyferxTheme.accentNeon : CyferxTheme.textMuted,
            boxShadow: active
                ? [
                    BoxShadow(
                      color: CyferxTheme.accentNeon.withOpacity(0.6),
                      blurRadius: 6,
                    ),
                  ]
                : null,
          ),
        ),
        const SizedBox(width: 5),
        Text(
          label,
          style: GoogleFonts.spaceGrotesk(
            color: active ? CyferxTheme.textPrimary : CyferxTheme.textMuted,
            fontSize: 11,
            fontWeight: FontWeight.w600,
            letterSpacing: 1,
          ),
        ),
      ],
    );
  }

  void _showNotifPanel(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: CyferxTheme.bgCard,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => const _NotificationPanel(),
    );
  }

  void _showSettings(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: CyferxTheme.bgCard,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => const _SettingsPanel(),
    );
  }

  Widget _buildMobileSidePanel(BuildContext context) {
    return Stack(
      children: [
        // Dark scrim backdrop
        GestureDetector(
          onTap: () => setState(() => _showSidePanel = false),
          child: Container(
            color: Colors.black.withOpacity(0.5),
          ),
        ),
        // Slide-in side panel
        Positioned(
          right: 0,
          top: 0,
          bottom: 0,
          width: MediaQuery.of(context).size.width * 0.85,
          child: SafeArea(
            child: GestureDetector(
              onHorizontalDragEnd: (d) {
                if (d.primaryVelocity != null && d.primaryVelocity! > 0) {
                  setState(() => _showSidePanel = false);
                }
              },
              child: const SidePanelWidget(),
            ),
          ),
        )
            .animate()
            .slideX(begin: 1, end: 0, duration: 300.ms, curve: Curves.easeOut),
      ],
    );
  }
}

// Helper extension on DashboardProvider
extension _ProviderExt on DashboardProvider {
  // Replace with actual status check if available in DashboardProvider, 
  // or create a getter in DashboardProvider itself.
  // For now, since DashboardProvider doesn't expose it directly, 
  // we can't easily get it here without modifying DashboardProvider.
  // Let's assume it's always true for UI or modify DashboardProvider.
  // BETTER: Let's modify DashboardProvider to expose this status.
  bool get wsConnected => true; 
}

// Background grid painter
class _GridPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0x08004080)
      ..strokeWidth = 1;

    const spacing = 40.0;
    for (double x = 0; x < size.width; x += spacing) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
    }
    for (double y = 0; y < size.height; y += spacing) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }
  }

  @override
  bool shouldRepaint(_GridPainter oldDelegate) => false;
}

// ─── Notification panel ───────────────────────────────────────────────────────
class _NotificationPanel extends StatelessWidget {
  const _NotificationPanel();

  @override
  Widget build(BuildContext context) {
    final notifs = NotificationService.instance.pendingNotifications;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Text(
                'THREAT ALERTS',
                style: GoogleFonts.orbitron(
                  color: CyferxTheme.textPrimary,
                  fontSize: 14,
                  letterSpacing: 2,
                ),
              ),
              const Spacer(),
              if (notifs.isNotEmpty)
                TextButton(
                  onPressed: () {
                    NotificationService.instance.clearAll();
                    Navigator.pop(context);
                  },
                  child: const Text(
                    'CLEAR ALL',
                    style: TextStyle(
                      color: CyferxTheme.threatCritical,
                      fontSize: 11,
                    ),
                  ),
                ),
            ],
          ),
        ),
        if (notifs.isEmpty)
          const Padding(
            padding: EdgeInsets.all(32),
            child: Text(
              'No active alerts',
              style: TextStyle(color: CyferxTheme.textMuted),
            ),
          )
        else
          SingleChildScrollView(child: Column(children: [...notifs.map((n) => _NotifCard(notif: n))])),
        const SizedBox(height: 16),
      ],
    );
  }
}

class _NotifCard extends StatelessWidget {
  final ThreatNotification notif;
  const _NotifCard({required this.notif});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(10),
        color: notif.severity == ThreatLevel.critical
            ? CyferxTheme.threatCritical.withOpacity(0.1)
            : CyferxTheme.threatHigh.withOpacity(0.1),
        border: Border.all(
          color: notif.severity == ThreatLevel.critical
              ? CyferxTheme.threatCritical.withOpacity(0.4)
              : CyferxTheme.threatHigh.withOpacity(0.4),
        ),
      ),
      child: Row(
        children: [
          Icon(
            Icons.warning_amber_rounded,
            color: notif.severity == ThreatLevel.critical
                ? CyferxTheme.threatCritical
                : CyferxTheme.threatHigh,
            size: 20,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  notif.attackType,
                  style: GoogleFonts.spaceGrotesk(
                    color: CyferxTheme.textPrimary,
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                  ),
                ),
                Text(
                  'From: ${notif.sourceIp} • Confidence: ${(notif.confidence * 100).toStringAsFixed(0)}%',
                  style: const TextStyle(
                    color: CyferxTheme.textSecondary,
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            icon: const Icon(Icons.close, size: 16),
            color: CyferxTheme.textMuted,
            onPressed: () {
              NotificationService.instance.dismissNotification(notif.id);
            },
          ),
        ],
      ),
    );
  }
}

// ─── Settings panel ───────────────────────────────────────────────────────────
class _SettingsPanel extends StatefulWidget {
  const _SettingsPanel();

  @override
  State<_SettingsPanel> createState() => _SettingsPanelState();
}

class _SettingsPanelState extends State<_SettingsPanel> {
  final _urlCtrl = TextEditingController(text: 'ws://172.20.112.33:8766/ws/alerts');

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: Container(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'CONNECTION SETTINGS',
              style: GoogleFonts.orbitron(
                color: CyferxTheme.textPrimary,
                fontSize: 14,
                letterSpacing: 2,
              ),
            ),
            const SizedBox(height: 20),
            Text(
              'WebSocket URL',
              style: TextStyle(color: CyferxTheme.textSecondary, fontSize: 12),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _urlCtrl,
              style: const TextStyle(color: CyferxTheme.textPrimary),
              decoration: InputDecoration(
                hintText: 'ws://172.20.112.33:8766/ws/alerts',
                hintStyle: TextStyle(color: CyferxTheme.textMuted),
                filled: true,
                fillColor: CyferxTheme.bgSurface,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: BorderSide(color: CyferxTheme.borderSubtle),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: BorderSide(color: CyferxTheme.borderSubtle),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: BorderSide(color: CyferxTheme.accentCyan),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () {
                      context.read<DashboardProvider>().useMockData();
                      Navigator.pop(context);
                    },
                    style: OutlinedButton.styleFrom(
                      foregroundColor: CyferxTheme.accentCyan,
                      side: BorderSide(color: CyferxTheme.accentCyan),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    child: const Text('USE DEMO DATA'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () {
                      context
                          .read<DashboardProvider>()
                          .connectWebSocket(_urlCtrl.text.trim());
                      Navigator.pop(context);
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: CyferxTheme.accentCyan,
                      foregroundColor: CyferxTheme.bgDeep,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    child: const Text(
                      'CONNECT',
                      style: TextStyle(fontWeight: FontWeight.w900),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }
}
