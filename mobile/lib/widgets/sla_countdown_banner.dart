import 'dart:async';

import 'package:flutter/material.dart';

import '../core/app_theme.dart';
import '../models/report.dart';

class SlaCountdownBanner extends StatefulWidget {
  final Report report;

  const SlaCountdownBanner({super.key, required this.report});

  @override
  State<SlaCountdownBanner> createState() => _SlaCountdownBannerState();
}

class _SlaCountdownBannerState extends State<SlaCountdownBanner> {
  Timer? _timer;
  Duration _remaining = Duration.zero;
  Duration _overdue = Duration.zero;

  @override
  void initState() {
    super.initState();
    _syncTimer();
  }

  @override
  void didUpdateWidget(covariant SlaCountdownBanner oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.report.id != widget.report.id ||
        oldWidget.report.status != widget.report.status ||
        oldWidget.report.slaDeadline != widget.report.slaDeadline ||
        oldWidget.report.slaBreached != widget.report.slaBreached) {
      _syncTimer();
    }
  }

  void _syncTimer() {
    _timer?.cancel();
    _timer = null;
    _updateRemaining();

    if (!widget.report.isSlaStopped && widget.report.slaDeadline != null) {
      _timer = Timer.periodic(const Duration(minutes: 1), (_) {
        if (mounted) _updateRemaining();
      });
    }
  }

  void _updateRemaining() {
    final deadline = widget.report.slaDeadline;
    if (widget.report.isSlaStopped || deadline == null) {
      if (mounted) {
        setState(() {
          _remaining = Duration.zero;
          _overdue = Duration.zero;
        });
      }
      return;
    }

    final diff = deadline.difference(DateTime.now());
    if (mounted) {
      setState(() {
        if (diff.isNegative) {
          _remaining = Duration.zero;
          _overdue = diff.abs();
        } else {
          _remaining = diff;
          _overdue = Duration.zero;
        }
      });
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  String _formatHm(Duration d) {
    final hours = d.inHours;
    final minutes = (d.inMinutes % 60).toString().padLeft(2, '0');
    return '${hours}j ${minutes}m';
  }

  String _humanDuration(Duration d) {
    final h = d.inHours;
    final m = d.inMinutes % 60;
    if (h > 0 && m > 0) return '$h jam $m menit';
    if (h > 0) return '$h jam';
    return '$m menit';
  }

  @override
  Widget build(BuildContext context) {
    final report = widget.report;

    if (report.status == 'done' || report.status == 'confirmed') {
      final breached = report.slaBreached;
      return _BannerCard(
        bg: breached ? AppColors.reopenedBg : AppColors.confirmedBg,
        borderColor: (breached ? AppColors.danger : AppColors.success).withAlpha(100),
        fg: breached ? AppColors.danger : AppColors.success,
        eyebrow: breached ? 'SLA TERLEWATI' : 'SLA TERPENUHI',
        headline: breached ? 'Melewati batas waktu' : 'Selesai tepat waktu',
        subtitle: breached
            ? 'SLA Terlewati'
            : 'SLA Terpenuhi (Selesai tepat waktu)',
        rightLabel: 'Status SLA',
        rightValue: breached ? 'Terlewati' : 'Tepat Waktu',
        icon: breached ? Icons.warning_amber_rounded : Icons.verified_rounded,
      );
    }

    final isOverdue = report.slaBreached ||
        report.slaDeadline == null ||
        _remaining <= Duration.zero;

    if (isOverdue) {
      final overdueText = _overdue > Duration.zero
          ? '+${_formatHm(_overdue)}'
          : 'Overdue';
      final subText = _overdue > Duration.zero
          ? 'Terlambat ${_humanDuration(_overdue)}'
          : 'Batas waktu penanganan telah terlewati';

      return _BannerCard(
        bg: AppColors.reopenedBg,
        borderColor: AppColors.danger.withAlpha(100),
        fg: AppColors.danger,
        eyebrow: 'SLA TERLEWATI',
        headline: 'Perlu tindakan segera',
        subtitle: subText,
        rightLabel: 'Lewat SLA',
        rightValue: overdueText,
        icon: Icons.warning_amber_rounded,
      );
    }

    final isUrgent = _remaining.inHours < 6 ||
        (_remaining.inHours == 6 && _remaining.inMinutes % 60 == 0);

    if (isUrgent) {
      return _BannerCard(
        bg: AppColors.pendingBg,
        borderColor: AppColors.warning.withAlpha(110),
        fg: AppColors.warning,
        eyebrow: 'BATAS SLA',
        headline: 'Segera ditangani',
        subtitle: 'Melewati SLA dalam ${_humanDuration(_remaining)}',
        rightLabel: 'Sisa SLA',
        rightValue: _formatHm(_remaining),
        icon: Icons.timer_outlined,
      );
    }

    return _BannerCard(
      bg: AppColors.primarySoftBg,
      borderColor: AppColors.primary.withAlpha(90),
      fg: AppColors.primary,
      eyebrow: 'TARGET SLA',
      headline: 'Dalam batas waktu',
      subtitle: 'Sisa waktu ${_humanDuration(_remaining)}',
      rightLabel: 'Sisa SLA',
      rightValue: _formatHm(_remaining),
      icon: Icons.timer_outlined,
    );
  }
}

class _BannerCard extends StatelessWidget {
  final Color bg;
  final Color borderColor;
  final Color fg;
  final String eyebrow;
  final String headline;
  final String subtitle;
  final String rightLabel;
  final String rightValue;
  final IconData icon;

  const _BannerCard({
    required this.bg,
    required this.borderColor,
    required this.fg,
    required this.eyebrow,
    required this.headline,
    required this.subtitle,
    required this.rightLabel,
    required this.rightValue,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: borderColor),
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: fg.withAlpha(28),
              shape: BoxShape.circle,
              border: Border.all(color: fg.withAlpha(90), width: 1.5),
            ),
            child: Icon(icon, color: fg, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  eyebrow,
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    color: fg,
                    letterSpacing: 0.6,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  headline,
                  style: AppTypography.h3.copyWith(color: AppColors.textPrimary),
                ),
                Text(
                  subtitle,
                  style: AppTypography.caption.copyWith(color: fg),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                rightLabel,
                style: AppTypography.caption.copyWith(fontSize: 10.5),
              ),
              const SizedBox(height: 2),
              Text(
                rightValue,
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: fg,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
