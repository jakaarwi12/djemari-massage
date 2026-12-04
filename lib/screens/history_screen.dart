import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../models/daily_report.dart';
import '../providers/app_state.dart';
import '../theme/app_theme.dart';
import '../utils/date_helper.dart';
import '../widgets/app_widgets.dart';
import '../widgets/month_selector.dart';
import '../widgets/report_card.dart';

class HistoryScreen extends StatelessWidget {
  const HistoryScreen({super.key, required this.onOpenReport});

  final void Function(DailyReport report) onOpenReport;

  Future<void> _pickMonth(BuildContext context, AppState state) async {
    final picked = await showMonthPicker(context, initial: state.selectedMonth);
    if (picked != null) {
      await state.selectMonth(picked);
    }
  }

  Future<bool> _confirmDelete(BuildContext context, DailyReport report) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          icon: Container(
            width: 56,
            height: 56,
            decoration: const BoxDecoration(
              color: AppColors.dangerSoft,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.delete_outline_rounded,
              color: AppColors.danger,
              size: 28,
            ),
          ),
          title: const Text('Hapus catatan?'),
          content: Text(
            'Catatan tanggal ${report.date.day} '
            '${monthYearLabel(report.date)} akan dihapus permanen.',
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 13, height: 1.5),
          ),
          actionsAlignment: MainAxisAlignment.center,
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Batal'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.danger,
                minimumSize: const Size(0, 44),
              ),
              child: const Text('Hapus'),
            ),
          ],
        );
      },
    );
    return result ?? false;
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final reports = state.reports;

    var runningTotal = 0;
    final reportWidgets = <Widget>[];
    for (final report in reports) {
      runningTotal += report.totalQty;
      reportWidgets.add(
        Dismissible(
          key: ValueKey('report-${report.id ?? report.storageDate}'),
          direction: DismissDirection.endToStart,
          background: Container(
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.only(right: 22),
            alignment: Alignment.centerRight,
            decoration: BoxDecoration(
              color: AppColors.danger,
              borderRadius: BorderRadius.circular(22),
            ),
            child: const Icon(
              Icons.delete_outline_rounded,
              color: Colors.white,
            ),
          ),
          confirmDismiss: (_) => _confirmDelete(context, report),
          onDismissed: (_) async {
            await state.deleteReport(report);
            if (!context.mounted) return;
            ScaffoldMessenger.of(context)
              ..hideCurrentSnackBar()
              ..showSnackBar(
                const SnackBar(content: Text('Catatan berhasil dihapus.')),
              );
          },
          child: ReportCard(
            state: state,
            report: report,
            cumulative: runningTotal,
            showCumulative: true,
            onTap: () => onOpenReport(report),
          ),
        ),
      );
    }

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark.copyWith(
        statusBarColor: Colors.transparent,
        systemNavigationBarColor: AppColors.bg,
        systemNavigationBarIconBrightness: Brightness.dark,
      ),
      child: SafeArea(
        bottom: false,
        child: RefreshIndicator(
          color: AppColors.primary,
          backgroundColor: Colors.white,
          onRefresh: state.refresh,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(
              parent: BouncingScrollPhysics(),
            ),
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 160),
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Riwayat',
                          style: Theme.of(context).textTheme.headlineMedium,
                        ),
                        const SizedBox(height: 3),
                        Text(
                          'Pilih bulan untuk melihat detail catatan',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                  Container(
                    width: 44,
                    height: 44,
                    decoration: const BoxDecoration(
                      color: AppColors.mint,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.receipt_long_rounded,
                      color: AppColors.primary,
                      size: 22,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              MonthSelectorBar(
                month: state.selectedMonth,
                canGoNext: state.selectedMonth.isBefore(
                  DateTime(DateTime.now().year, DateTime.now().month),
                ),
                onPrevious: state.goToPreviousMonth,
                onNext: state.goToNextMonth,
                onPick: () => _pickMonth(context, state),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: _MiniStat(
                      icon: Icons.spa_rounded,
                      value: '${state.totalServices}',
                      label: 'Total layanan',
                      color: AppColors.primary,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _MiniStat(
                      icon: Icons.event_available_rounded,
                      value: '${state.activeDays}',
                      label: 'Hari aktif',
                      color: AppColors.accent,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Catatan ${monthYearLabel(state.selectedMonth)}',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                  ),
                  if (!state.selectedMonthIsCurrent)
                    TextButton(
                      onPressed: () => state.selectMonth(DateTime.now()),
                      child: const Text('Bulan ini'),
                    ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                'Angka dalam kurung adalah total kumulatif bulan ini.',
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: 12),
              if (state.loading)
                const Padding(
                  padding: EdgeInsets.only(bottom: 14),
                  child: ClipRRect(
                    borderRadius: BorderRadius.all(Radius.circular(99)),
                    child: LinearProgressIndicator(minHeight: 3),
                  ),
                ),
              if (reports.isEmpty)
                EmptyState(
                  icon: Icons.event_note_outlined,
                  title: 'Belum ada catatan',
                  message:
                      'Tidak ada catatan di ${monthYearLabel(state.selectedMonth)}. '
                      'Pilih bulan lain atau mulai catat layanan hari ini.',
                  actionLabel: 'Catat sekarang',
                  onAction: () =>
                      onOpenReport(DailyReport(date: DateTime.now())),
                )
              else
                ...reportWidgets,
            ],
          ),
        ),
      ),
    );
  }
}

class _MiniStat extends StatelessWidget {
  const _MiniStat({
    required this.icon,
    required this.value,
    required this.label,
    required this.color,
  });

  final IconData icon;
  final String value;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, size: 19, color: color),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  value,
                  style: const TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 19,
                    height: 1.1,
                    fontWeight: FontWeight.w700,
                    color: AppColors.ink,
                  ),
                ),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 9.5,
                    color: AppColors.muted,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
