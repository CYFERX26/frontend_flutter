import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../services/dashboard_provider.dart';
import '../theme/cyferx_theme.dart';

class ModeToggleBar extends StatelessWidget {
  const ModeToggleBar({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<DashboardProvider>(
      builder: (ctx, provider, _) {
        final isAI = provider.isAiMode;

        return Container(
          margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            color: CyferxTheme.bgCard,
            border: Border.all(
              color: isAI
                  ? CyferxTheme.accentCyan.withOpacity(0.3)
                  : CyferxTheme.accentPurple.withOpacity(0.3),
              width: 1,
            ),
          ),
          child: Row(
            children: [
              // Mode indicator icon
              _ModeIcon(isAI: isAI),
              const SizedBox(width: 12),

              // Label
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      children: [
                        Text(
                          isAI ? 'AI AUTO-RESPONSE' : 'MANUAL CONTROL',
                          style: GoogleFonts.orbitron(
                            color: isAI
                                ? CyferxTheme.accentCyan
                                : CyferxTheme.accentPurple,
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 1.5,
                          ),
                        ),
                        const SizedBox(width: 8),
                        _ActiveBadge(isAI: isAI),
                      ],
                    ),
                    Text(
                      isAI
                          ? 'AI is autonomously detecting & blocking threats'
                          : 'FCM alerts will notify you — manual decisions required',
                      style: TextStyle(
                        color: CyferxTheme.textSecondary,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(width: 12),

              // Toggle switch
              _ModeSwitch(
                isAI: isAI,
                onToggle: () => _confirmToggle(context, provider),
              ),
            ],
          ),
        );
      },
    );
  }

  void _confirmToggle(BuildContext context, DashboardProvider provider) {
    final isAI = provider.isAiMode;
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: CyferxTheme.bgCard,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(
          isAI ? 'Switch to Manual Mode?' : 'Switch to AI Mode?',
          style: GoogleFonts.orbitron(
            color: CyferxTheme.textPrimary,
            fontSize: 14,
            letterSpacing: 1,
          ),
        ),
        content: Text(
          isAI
              ? 'AI will stop auto-blocking. You will receive FCM push notifications when threats are detected. You must manually approve actions.'
              : 'AI will resume autonomous threat detection and auto-response. You will not be notified for every event.',
          style: TextStyle(color: CyferxTheme.textSecondary, fontSize: 13),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text('CANCEL',
                style: TextStyle(color: CyferxTheme.textMuted)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor:
                  isAI ? CyferxTheme.accentPurple : CyferxTheme.accentCyan,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            onPressed: () {
              provider.toggleMode();
              Navigator.pop(ctx);
            },
            child: Text(isAI ? 'ENABLE MANUAL' : 'ENABLE AI',
                style: const TextStyle(color: Colors.black)),
          ),
        ],
      ),
    );
  }
}

class _ModeIcon extends StatelessWidget {
  final bool isAI;
  const _ModeIcon({required this.isAI});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 44,
      height: 44,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        gradient: LinearGradient(
          colors: isAI
              ? [
                  CyferxTheme.accentCyan.withOpacity(0.2),
                  CyferxTheme.accentBlue.withOpacity(0.1)
                ]
              : [
                  CyferxTheme.accentPurple.withOpacity(0.2),
                  CyferxTheme.accentPurple.withOpacity(0.05)
                ],
        ),
        border: Border.all(
          color: isAI
              ? CyferxTheme.accentCyan.withOpacity(0.3)
              : CyferxTheme.accentPurple.withOpacity(0.3),
        ),
      ),
      child: Icon(
        isAI ? Icons.memory : Icons.person_outline,
        color: isAI ? CyferxTheme.accentCyan : CyferxTheme.accentPurple,
        size: 22,
      ),
    )
        .animate(onPlay: (c) => c.repeat(reverse: true))
        .shimmer(
          duration: 2.seconds,
          color: isAI
              ? CyferxTheme.accentCyan.withOpacity(0.05)
              : CyferxTheme.accentPurple.withOpacity(0.05),
        );
  }
}

class _ActiveBadge extends StatelessWidget {
  final bool isAI;
  const _ActiveBadge({required this.isAI});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(4),
        color: isAI
            ? CyferxTheme.accentNeon.withOpacity(0.15)
            : CyferxTheme.accentPurple.withOpacity(0.15),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 5,
            height: 5,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: isAI ? CyferxTheme.accentNeon : CyferxTheme.accentPurple,
            ),
          )
              .animate(onPlay: (c) => c.repeat(reverse: true))
              .scaleXY(begin: 0.8, end: 1.2, duration: 800.ms),
          const SizedBox(width: 4),
          Text(
            'ACTIVE',
            style: TextStyle(
              color: isAI ? CyferxTheme.accentNeon : CyferxTheme.accentPurple,
              fontSize: 8,
              fontWeight: FontWeight.w900,
              letterSpacing: 1,
            ),
          ),
        ],
      ),
    );
  }
}

class _ModeSwitch extends StatelessWidget {
  final bool isAI;
  final VoidCallback onToggle;
  const _ModeSwitch({required this.isAI, required this.onToggle});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onToggle,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        width: 58,
        height: 32,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          color: isAI
              ? CyferxTheme.accentCyan.withOpacity(0.15)
              : CyferxTheme.accentPurple.withOpacity(0.15),
          border: Border.all(
            color: isAI ? CyferxTheme.accentCyan : CyferxTheme.accentPurple,
            width: 1.5,
          ),
        ),
        child: AnimatedAlign(
          duration: const Duration(milliseconds: 300),
          curve: Curves.elasticOut,
          alignment: isAI ? Alignment.centerRight : Alignment.centerLeft,
          child: Container(
            width: 24,
            height: 24,
            margin: const EdgeInsets.symmetric(horizontal: 3),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: isAI ? CyferxTheme.accentCyan : CyferxTheme.accentPurple,
              boxShadow: [
                BoxShadow(
                  color: isAI
                      ? CyferxTheme.accentCyan.withOpacity(0.5)
                      : CyferxTheme.accentPurple.withOpacity(0.5),
                  blurRadius: 8,
                ),
              ],
            ),
            child: Icon(
              isAI ? Icons.memory : Icons.person,
              size: 12,
              color: CyferxTheme.bgDeep,
            ),
          ),
        ),
      ),
    );
  }
}
