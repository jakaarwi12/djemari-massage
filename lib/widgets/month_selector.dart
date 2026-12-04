import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import '../utils/date_helper.dart';

/// Bar pemilih bulan dengan panah kiri/kanan dan tombol kalender.
class MonthSelectorBar extends StatelessWidget {
  const MonthSelectorBar({
    super.key,
    required this.month,
    required this.onPrevious,
    required this.onNext,
    required this.onPick,
    this.dark = false,
    this.canGoNext = true,
  });

  final DateTime month;
  final VoidCallback onPrevious;
  final VoidCallback onNext;
  final VoidCallback onPick;
  final bool dark;
  final bool canGoNext;

  @override
  Widget build(BuildContext context) {
    final foreground = dark ? Colors.white : AppColors.ink;
    final muted = dark ? Colors.white.withValues(alpha: 0.45) : AppColors.muted;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 5),
      decoration: BoxDecoration(
        color: dark ? Colors.white.withValues(alpha: 0.12) : Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: dark ? Colors.white.withValues(alpha: 0.18) : AppColors.line,
        ),
      ),
      child: Row(
        children: [
          _ArrowButton(
            icon: Icons.chevron_left_rounded,
            color: foreground,
            onTap: onPrevious,
          ),
          Expanded(
            child: InkWell(
              onTap: onPick,
              borderRadius: BorderRadius.circular(12),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.calendar_month_rounded,
                      size: 16,
                      color: dark
                          ? Colors.white.withValues(alpha: 0.9)
                          : AppColors.primary,
                    ),
                    const SizedBox(width: 7),
                    Text(
                      monthYearLabel(month),
                      style: TextStyle(
                        fontFamily: 'Poppins',
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: foreground,
                      ),
                    ),
                    const SizedBox(width: 5),
                    Icon(
                      Icons.expand_more_rounded,
                      size: 17,
                      color: dark
                          ? Colors.white.withValues(alpha: 0.8)
                          : AppColors.muted,
                    ),
                  ],
                ),
              ),
            ),
          ),
          _ArrowButton(
            icon: Icons.chevron_right_rounded,
            color: canGoNext ? foreground : muted,
            onTap: canGoNext ? onNext : null,
          ),
        ],
      ),
    );
  }
}

class _ArrowButton extends StatelessWidget {
  const _ArrowButton({
    required this.icon,
    required this.color,
    required this.onTap,
  });

  final IconData icon;
  final Color color;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 34,
      height: 34,
      child: Material(
        color: Colors.transparent,
        shape: const CircleBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Icon(icon, size: 21, color: color),
        ),
      ),
    );
  }
}

/// Membuka sheet pemilih bulan. Mengembalikan bulan yang dipilih atau null.
Future<DateTime?> showMonthPicker(
  BuildContext context, {
  required DateTime initial,
  DateTime? first,
  DateTime? last,
}) {
  final now = DateTime.now();
  final firstMonth = DateTime(
    (first ?? DateTime(2020)).year,
    (first ?? DateTime(2020)).month,
  );
  final lastMonth = DateTime(
    (last ?? DateTime(now.year, now.month)).year,
    (last ?? DateTime(now.year, now.month)).month,
  );
  final safeInitial = DateTime(initial.year, initial.month);

  return showModalBottomSheet<DateTime>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (context) {
      return _MonthPickerSheet(
        initial: safeInitial,
        first: firstMonth,
        last: lastMonth,
      );
    },
  );
}

class _MonthPickerSheet extends StatefulWidget {
  const _MonthPickerSheet({
    required this.initial,
    required this.first,
    required this.last,
  });

  final DateTime initial;
  final DateTime first;
  final DateTime last;

  @override
  State<_MonthPickerSheet> createState() => _MonthPickerSheetState();
}

class _MonthPickerSheetState extends State<_MonthPickerSheet> {
  late int _year;

  @override
  void initState() {
    super.initState();
    _year = widget.initial.year;
  }

  bool _monthDisabled(int month) {
    final date = DateTime(_year, month);
    return date.isBefore(widget.first) || date.isAfter(widget.last);
  }

  @override
  Widget build(BuildContext context) {
    final current = DateTime.now();
    final canPrevYear = _year > widget.first.year;
    final canNextYear = _year < widget.last.year;

    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      padding: EdgeInsets.fromLTRB(
        20,
        10,
        20,
        18 + MediaQuery.paddingOf(context).bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 42,
            height: 4,
            decoration: BoxDecoration(
              color: AppColors.line,
              borderRadius: BorderRadius.circular(99),
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Text(
                'Pilih bulan',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const Spacer(),
              IconButton(
                onPressed: () => Navigator.pop(context),
                icon: const Icon(Icons.close_rounded),
                style: IconButton.styleFrom(
                  backgroundColor: AppColors.bg,
                  foregroundColor: AppColors.inkSoft,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              IconButton(
                onPressed: canPrevYear ? () => setState(() => _year--) : null,
                icon: const Icon(Icons.chevron_left_rounded),
              ),
              SizedBox(
                width: 100,
                child: Text(
                  '$_year',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ),
              IconButton(
                onPressed: canNextYear ? () => setState(() => _year++) : null,
                icon: const Icon(Icons.chevron_right_rounded),
              ),
            ],
          ),
          const SizedBox(height: 6),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 3,
              childAspectRatio: 2.35,
              mainAxisSpacing: 8,
              crossAxisSpacing: 8,
            ),
            itemCount: 12,
            itemBuilder: (context, index) {
              final month = index + 1;
              final date = DateTime(_year, month);
              final disabled = _monthDisabled(month);
              final selected =
                  date.year == widget.initial.year &&
                  date.month == widget.initial.month;
              final isCurrent =
                  date.year == current.year && date.month == current.month;

              return InkWell(
                onTap: disabled ? null : () => Navigator.pop(context, date),
                borderRadius: BorderRadius.circular(14),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 160),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: selected ? AppColors.primary : AppColors.bg,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: selected
                          ? AppColors.primary
                          : isCurrent
                          ? AppColors.primary.withValues(alpha: 0.45)
                          : Colors.transparent,
                    ),
                  ),
                  child: Text(
                    kLongMonths[index],
                    style: TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 12,
                      fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                      color: disabled
                          ? AppColors.muted.withValues(alpha: 0.45)
                          : selected
                          ? Colors.white
                          : AppColors.inkSoft,
                    ),
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: _monthDisabled(current.month) || current.year != _year
                  ? null
                  : () => Navigator.pop(
                      context,
                      DateTime(current.year, current.month),
                    ),
              icon: const Icon(Icons.today_rounded, size: 18),
              label: const Text('Bulan ini'),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.primary,
                side: const BorderSide(color: AppColors.line),
                minimumSize: const Size(0, 46),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
