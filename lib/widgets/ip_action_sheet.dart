import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_fonts/google_fonts.dart';
import '../models/network_log.dart';
import '../theme/cyferx_theme.dart';

enum BanDuration { mins15, hour1, hours6, day1, week1, permanent }

class IpActionSheet extends StatefulWidget {
  final NetworkLogEntry entry;
  const IpActionSheet({super.key, required this.entry});

  @override
  State<IpActionSheet> createState() => _IpActionSheetState();
}

class _IpActionSheetState extends State<IpActionSheet> {
  bool _banExecuted = false;
  BanDuration? _selectedBan;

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

          const SizedBox(height: 20),

          // Section: Quick actions
          Text(
            'QUICK ACTIONS',
            style: GoogleFonts.orbitron(
              color: CyferxTheme.textMuted,
              fontSize: 10,
              letterSpacing: 2,
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              _QuickAction(
                icon: Icons.block,
                label: 'BLOCK IP',
                color: CyferxTheme.threatCritical,
                onTap: () => _executeBan(BanDuration.permanent),
              ),
              const SizedBox(width: 8),
              _QuickAction(
                icon: Icons.report_outlined,
                label: 'MARK SAFE',
                color: CyferxTheme.accentNeon,
                onTap: () => Navigator.pop(context),
              ),
              const SizedBox(width: 8),
              _QuickAction(
                icon: Icons.visibility_outlined,
                label: 'MONITOR',
                color: CyferxTheme.accentBlue,
                onTap: () => Navigator.pop(context),
              ),
            ],
          ),

          const SizedBox(height: 20),

          // Section: Ban options
          Text(
            'BAN DURATION',
            style: GoogleFonts.orbitron(
              color: CyferxTheme.textMuted,
              fontSize: 10,
              letterSpacing: 2,
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _BanChip(
                label: '15 MIN',
                subtitle: 'Cool down',
                duration: BanDuration.mins15,
                selected: _selectedBan == BanDuration.mins15,
                color: CyferxTheme.threatMedium,
                onTap: () => setState(() => _selectedBan = BanDuration.mins15),
              ),
              _BanChip(
                label: '1 HOUR',
                subtitle: 'Short block',
                duration: BanDuration.hour1,
                selected: _selectedBan == BanDuration.hour1,
                color: CyferxTheme.threatMedium,
                onTap: () => setState(() => _selectedBan = BanDuration.hour1),
              ),
              _BanChip(
                label: '6 HOURS',
                subtitle: 'Extended',
                duration: BanDuration.hours6,
                selected: _selectedBan == BanDuration.hours6,
                color: CyferxTheme.threatHigh,
                onTap: () => setState(() => _selectedBan = BanDuration.hours6),
              ),
              _BanChip(
                label: '1 DAY',
                subtitle: 'Daily ban',
                duration: BanDuration.day1,
                selected: _selectedBan == BanDuration.day1,
                color: CyferxTheme.threatHigh,
                onTap: () => setState(() => _selectedBan = BanDuration.day1),
              ),
              _BanChip(
                label: '1 WEEK',
                subtitle: 'Weekly ban',
                duration: BanDuration.week1,
                selected: _selectedBan == BanDuration.week1,
                color: CyferxTheme.threatCritical,
                onTap: () => setState(() => _selectedBan = BanDuration.week1),
              ),
              _BanChip(
                label: '♾ PERMANENT',
                subtitle: 'Forever',
                duration: BanDuration.permanent,
                selected: _selectedBan == BanDuration.permanent,
                color: CyferxTheme.threatCritical,
                onTap: () =>
                    setState(() => _selectedBan = BanDuration.permanent),
              ),
            ],
          ),

          if (_selectedBan != null) ...[
            const SizedBox(height: 16),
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
                onPressed: () => _executeBan(_selectedBan!),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.security, size: 18),
                    const SizedBox(width: 8),
                    Text(
                      'EXECUTE BAN — ${_banLabel(_selectedBan!)}',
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
            'BAN EXECUTED',
            style: GoogleFonts.orbitron(
              color: CyferxTheme.accentNeon,
              fontSize: 16,
              fontWeight: FontWeight.w900,
              letterSpacing: 2,
            ),
          ).animate().fadeIn(delay: 300.ms),
          const SizedBox(height: 8),
          Text(
            '${widget.entry.sourceIp} has been blocked — ${_banLabel(_selectedBan ?? BanDuration.permanent)}',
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

  void _executeBan(BanDuration duration) {
    // TODO: Call your backend API to actually ban the IP
    // e.g., http.post('$backendUrl/ban', body: {ip: ..., duration: ...})
    setState(() {
      _selectedBan = duration;
      _banExecuted = true;
    });
  }

  String _banLabel(BanDuration d) {
    switch (d) {
      case BanDuration.mins15:
        return '15 minutes';
      case BanDuration.hour1:
        return '1 hour';
      case BanDuration.hours6:
        return '6 hours';
      case BanDuration.day1:
        return '1 day';
      case BanDuration.week1:
        return '1 week';
      case BanDuration.permanent:
        return 'Permanently';
    }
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

class _QuickAction extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;
  const _QuickAction({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(10),
            color: color.withOpacity(0.08),
            border: Border.all(color: color.withOpacity(0.3)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, color: color, size: 20),
              const SizedBox(height: 4),
              Text(
                label,
                style: TextStyle(
                    color: color, fontSize: 9, fontWeight: FontWeight.w800, letterSpacing: 0.5),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BanChip extends StatelessWidget {
  final String label;
  final String subtitle;
  final BanDuration duration;
  final bool selected;
  final Color color;
  final VoidCallback onTap;

  const _BanChip({
    required this.label,
    required this.subtitle,
    required this.duration,
    required this.selected,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(8),
          color: selected ? color.withOpacity(0.15) : CyferxTheme.bgDeep,
          border: Border.all(
            color: selected ? color : CyferxTheme.borderSubtle,
            width: selected ? 1.5 : 1,
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              label,
              style: TextStyle(
                color: selected ? color : CyferxTheme.textSecondary,
                fontSize: 11,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.5,
              ),
            ),
            Text(
              subtitle,
              style: TextStyle(
                  color: CyferxTheme.textMuted,
                  fontSize: 9),
            ),
          ],
        ),
      ),
    );
  }
}
