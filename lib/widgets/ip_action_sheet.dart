import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../models/network_log.dart';
import '../services/dashboard_provider.dart';
import '../theme/cyferx_theme.dart';

class IpActionSheet extends StatefulWidget {
  final NetworkLogEntry entry;
  const IpActionSheet({super.key, required this.entry});

  @override
  State<IpActionSheet> createState() => _IpActionSheetState();
}

class _IpActionSheetState extends State<IpActionSheet> {
  bool _banExecuted = false;

  @override
  Widget build(BuildContext context) {
    final entry = widget.entry;
    final color = entry.threatColor;

    return Container(
      margin: const EdgeInsets.fromLTRB(12, 0, 12, 24),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        color: CyferxTheme.bgCard,
        border: Border.all(color: color.withOpacity(0.3), width: 1.5),
        boxShadow: [
          BoxShadow(
            color: color.withOpacity(0.15),
            blurRadius: 30,
            spreadRadius: -5,
          ),
        ],
      ),
      child: _banExecuted ? _buildSuccessState() : _buildActionPanel(entry, color),
    );
  }

  Widget _buildActionPanel(NetworkLogEntry entry, Color color) {
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  color: color.withOpacity(0.1),
                ),
                child: Icon(Icons.gps_fixed, color: color, size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          entry.sourceIp,
                          style: GoogleFonts.robotoMono(
                            color: color,
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(width: 10),
                        GestureDetector(
                          onTap: () {
                            Clipboard.setData(
                                ClipboardData(text: entry.sourceIp));
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: const Text('IP copied'),
                                backgroundColor: CyferxTheme.accentCyan,
                                duration: const Duration(seconds: 1),
                              ),
                            );
                          },
                          child: Icon(Icons.copy,
                              size: 14, color: CyferxTheme.textMuted),
                        ),
                      ],
                    ),
                    Text(
                      entry.attackType ?? entry.logType.name.toUpperCase(),
                      style: TextStyle(color: CyferxTheme.textSecondary, fontSize: 12),
                    ),
                  ],
                ),
              ),
              _buildSeverityBadge(entry),
            ],
          ),

          const SizedBox(height: 16),

          // Details row
          _buildDetailRow(entry),

          // SHAP Threat Forensics (if available)
          if (entry.hasShapData) ...[
            const SizedBox(height: 16),
            _buildShapSection(entry),
          ],

          const SizedBox(height: 24),

          // Single Block Button
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: CyferxTheme.threatCritical,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                elevation: 0,
              ),
              onPressed: _executeBan,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.security, size: 18),
                  const SizedBox(width: 8),
                  Text(
                    'BLOCK IP',
                    style: GoogleFonts.orbitron(
                      fontWeight: FontWeight.w800,
                      fontSize: 12,
                      letterSpacing: 1,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSuccessState() {
    return Padding(
      padding: const EdgeInsets.all(32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: CyferxTheme.accentNeon.withOpacity(0.1),
              border: Border.all(color: CyferxTheme.accentNeon, width: 2),
            ),
            child: const Icon(Icons.check, color: CyferxTheme.accentNeon, size: 32),
          )
              .animate()
              .scaleXY(begin: 0.5, end: 1.0, duration: 400.ms, curve: Curves.elasticOut),
          const SizedBox(height: 16),
          Text(
            'BLOCK EXECUTED',
            style: GoogleFonts.orbitron(
              color: CyferxTheme.accentNeon,
              fontSize: 16,
              fontWeight: FontWeight.w900,
              letterSpacing: 2,
            ),
          ).animate().fadeIn(delay: 300.ms),
          const SizedBox(height: 8),
          Text(
            '${widget.entry.sourceIp} has been blocked permanently',
            style: TextStyle(
              color: CyferxTheme.textSecondary,
              fontSize: 12,
            ),
            textAlign: TextAlign.center,
          ).animate().fadeIn(delay: 400.ms),
          const SizedBox(height: 20),
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(
              'CLOSE',
              style: TextStyle(color: CyferxTheme.textMuted),
            ),
          ),
        ],
      ),
    );
  }

  void _executeBan() {
    final provider = Provider.of<DashboardProvider>(context, listen: false);
    provider.sendBlockIp(widget.entry.sourceIp);
    setState(() {
      _banExecuted = true;
    });
  }

  Widget _buildSeverityBadge(NetworkLogEntry entry) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(8),
        color: entry.threatColor.withOpacity(0.1),
        border: Border.all(color: entry.threatColor.withOpacity(0.4)),
      ),
      child: Column(
        children: [
          Text(
            entry.threatLabel,
            style: TextStyle(
              color: entry.threatColor,
              fontSize: 10,
              fontWeight: FontWeight.w900,
              letterSpacing: 1,
            ),
          ),
          if (entry.confidence != null)
            Text(
              '${(entry.confidence! * 100).toStringAsFixed(0)}%',
              style: TextStyle(
                  color: entry.threatColor, fontSize: 16, fontWeight: FontWeight.w900),
            ),
        ],
      ),
    );
  }

  Widget _buildDetailRow(NetworkLogEntry entry) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(10),
        color: CyferxTheme.bgDeep,
        border: Border.all(color: CyferxTheme.borderSubtle),
      ),
      child: Row(
        children: [
          _Detail('PROTO', entry.protocol),
          const _Divider(),
          _Detail('DEST IP', entry.destIp),
          if (entry.destPort != null) ...[
            const _Divider(),
            _Detail('PORT', '${entry.destPort}'),
          ],
          if (entry.details?['failed_logins'] != null) ...[
            const _Divider(),
            _Detail('FAILS', '${entry.details!['failed_logins']}'),
          ],
        ],
      ),
    );
  }

  Widget _buildShapSection(NetworkLogEntry entry) {
    final explanations = entry.shapExplanation ?? [];
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(10),
        color: CyferxTheme.accentPurple.withOpacity(0.04),
        border: Border.all(color: CyferxTheme.accentPurple.withOpacity(0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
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
                style: TextStyle(color: CyferxTheme.textMuted, fontSize: 9),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 140),
            child: SingleChildScrollView(
              child: Wrap(
                spacing: 6.0,
                runSpacing: 6.0,
                children: explanations.map((exp) {
                  final isPositive = exp['direction'] == 'positive';
                  final chipColor = isPositive
                      ? CyferxTheme.threatHigh
                      : CyferxTheme.accentCyan;
                  final arrow = isPositive ? '↑' : '↓';
                  final pct = exp['contribution_pct'];
                  final pctStr = pct != null ? ' ($pct%)' : '';

                  return Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(6),
                      color: chipColor.withOpacity(0.08),
                      border: Border.all(color: chipColor.withOpacity(0.25)),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(arrow,
                            style: TextStyle(
                                color: chipColor,
                                fontSize: 11,
                                fontWeight: FontWeight.w900)),
                        const SizedBox(width: 3),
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
            ),
          ),
        ],
      ),
    );
  }
}

class _Detail extends StatelessWidget {
  final String label;
  final String value;
  const _Detail(this.label, this.value);

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Text(label,
              style:
                  TextStyle(color: CyferxTheme.textMuted, fontSize: 9, letterSpacing: 1)),
          Text(
            value,
            style: GoogleFonts.robotoMono(
                color: CyferxTheme.textPrimary, fontSize: 12, fontWeight: FontWeight.w700),
          ),
        ],
      ),
    );
  }
}

class _Divider extends StatelessWidget {
  const _Divider();

  @override
  Widget build(BuildContext context) {
    return Container(
        width: 1, height: 28, color: CyferxTheme.borderSubtle,
        margin: const EdgeInsets.symmetric(horizontal: 4));
  }
}
