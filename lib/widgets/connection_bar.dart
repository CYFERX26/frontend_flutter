import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../services/websocket_service.dart';
import '../services/dashboard_provider.dart';
import '../theme/cyferx_theme.dart';

class ConnectionStatusBar extends StatelessWidget {
  const ConnectionStatusBar({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer2<WebSocketService, DashboardProvider>(
      builder: (ctx, ws, dashboard, _) {
        final isConnected = ws.isConnected;
        final color = isConnected
            ? CyferxTheme.accentNeon
            : ws.status == ConnectionStatus.connecting
                ? CyferxTheme.threatMedium
                : CyferxTheme.threatCritical;

        final label = ws.status == ConnectionStatus.connected
            ? 'CONNECTED — ${ws.wsUrl}'
            : ws.status == ConnectionStatus.connecting
                ? 'CONNECTING...'
                : ws.status == ConnectionStatus.error
                    ? 'CONNECTION ERROR — retrying...'
                    : 'DISCONNECTED';

        final modeLabel = dashboard.isAiMode ? 'AI RESPONSE' : 'MANUAL';
        final modeColor = dashboard.isAiMode
            ? CyferxTheme.accentCyan
            : CyferxTheme.accentPurple;

        return Container(
          margin: const EdgeInsets.fromLTRB(16, 0, 16, 8),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8),
            color: color.withOpacity(0.06),
            border: Border.all(color: color.withOpacity(0.2)),
          ),
          child: Row(
            children: [
              Container(
                width: 6,
                height: 6,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: color,
                  boxShadow: [
                    BoxShadow(
                        color: color.withOpacity(0.5),
                        blurRadius: 6)
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  label,
                  style: GoogleFonts.robotoMono(
                    color: color,
                    fontSize: 10,
                    letterSpacing: 0.5,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                modeLabel,
                style: TextStyle(
                  color: modeColor.withOpacity(0.9),
                  fontSize: 9,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1,
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
