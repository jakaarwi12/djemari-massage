import 'package:flutter/material.dart';

import '../models/daily_report.dart';
import '../providers/app_state.dart';
import '../theme/app_theme.dart';
import '../utils/date_helper.dart';
import 'app_widgets.dart';

/// Kartu ringkasan satu hari. `cumulative` ditampilkan dalam tanda kurung,
/// meniru catatan manual pemilik (mis. `(11)` = total sampai hari itu).
class ReportCard extends StatelessWidget {
  const ReportCard({
    super.key,
    required this.state,
    required this.report,
    this.cumulative,
    this.onTap,
    this.showCumulative = false,
  });

  final AppState state;
  final DailyReport report;
  final int? cumulative;
  final VoidCallback? onTap;
  final bool showCumulative;

  @override
  Widget build(BuildContext context) {
    final items = state.sortedItems(report);
    final isToday = isSameDay(report.date, DateTime.now());
    final dateColor = isToday ? AppColors.accent : AppColors.primary;

    return AppCard(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      onTap: onTap,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 54,
            height: 60,
            decoration: BoxDecoration(
              color: isToday ? AppColors.accentSoft : AppColors.mint,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  '${report.date.day}',
                  style: TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 21,
                    height: 1.05,
                    fontWeight: FontWeight.w700,
                    color: dateColor,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  shortMonth(report.date).toUpperCase(),
                  style: TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 9,
                    letterSpacing: 0.7,
                    fontWeight: FontWeight.w600,
                    color: dateColor.withValues(alpha: 0.8),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        '${shortWeekday(report.date)}, '
                        '${report.date.day} ${shortMonth(report.date)} '
                        '${report.date.year}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontFamily: 'Poppins',
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: AppColors.ink,
                        ),
                      ),
                    ),
                    if (isToday)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.accentSoft,
                          borderRadius: BorderRadius.circular(99),
                        ),
                        child: const Text(
                          'Hari ini',
                          style: TextStyle(
                            fontFamily: 'Poppins',
                            fontSize: 8.5,
                            fontWeight: FontWeight.w600,
                            color: AppColors.inkSoft,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 7),
                Wrap(
                  spacing: 5,
                  runSpacing: 5,
                  children: items
                      .map(
                        (entry) => _ServiceChip(
                          code: entry.key,
                          qty: entry.value,
                          color: state.typeFor(entry.key).color,
                        ),
                      )
                      .toList(),
                ),
                if (report.note.trim().isNotEmpty) ...[
                  const SizedBox(height: 7),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Padding(
                        padding: EdgeInsets.only(top: 1),
                        child: Icon(
                          Icons.sticky_note_2_outlined,
                          size: 12,
                          color: AppColors.muted,
                        ),
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          report.note.trim(),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontFamily: 'Poppins',
                            fontSize: 10.5,
                            color: AppColors.muted,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '${report.totalQty}',
                style: const TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 21,
                  height: 1.1,
                  fontWeight: FontWeight.w700,
                  color: AppColors.primary,
                ),
              ),
              const Text(
                'layanan',
                style: TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 8.5,
                  color: AppColors.muted,
                ),
              ),
              if (showCumulative && cumulative != null) ...[
                const SizedBox(height: 5),
                Text(
                  '($cumulative)',
                  style: TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                    color: AppColors.muted.withValues(alpha: 0.9),
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

class _ServiceChip extends StatelessWidget {
  const _ServiceChip({
    required this.code,
    required this.qty,
    required this.color,
  });

  final String code;
  final int qty;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3.5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.11),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 5,
            height: 5,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 4),
          Text(
            qty > 1 ? '$code ×$qty' : code,
            style: const TextStyle(
              fontFamily: 'Poppins',
              fontSize: 10,
              fontWeight: FontWeight.w600,
              color: AppColors.ink,
            ),
          ),
        ],
      ),
    );
  }
}
