import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../models/daily_report.dart';
import '../providers/app_state.dart';
import '../services/update_service.dart';
import '../theme/app_theme.dart';
import '../utils/currency.dart';
import '../utils/date_helper.dart';
import '../widgets/app_widgets.dart';
import '../widgets/month_selector.dart';
import '../widgets/report_card.dart';
import 'revenue_settings_screen.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({
    super.key,
    required this.onOpenReport,
    required this.onOpenHistory,
  });

  final void Function(DailyReport? report) onOpenReport;
  final VoidCallback onOpenHistory;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final reports = state.reports;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light.copyWith(
        statusBarColor: Colors.transparent,
        systemNavigationBarColor: AppColors.bg,
        systemNavigationBarIconBrightness: Brightness.dark,
      ),
      child: RefreshIndicator(
        color: AppColors.primary,
        backgroundColor: Colors.white,
        onRefresh: state.refresh,
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(
            parent: BouncingScrollPhysics(),
          ),
          slivers: [
            SliverToBoxAdapter(
              child: _HeroHeader(state: state, onOpenReport: onOpenReport),
            ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 18, 16, 150),
              sliver: SliverList(
                delegate: SliverChildListDelegate([
                  if (state.loading)
                    const Padding(
                      padding: EdgeInsets.only(bottom: 14),
                      child: ClipRRect(
                        borderRadius: BorderRadius.all(Radius.circular(99)),
                        child: LinearProgressIndicator(minHeight: 3),
                      ),
                    ),
                  _ActivityCard(state: state),
                  const SizedBox(height: 14),
                  _RevenueCard(state: state),
                  const SizedBox(height: 14),
                  _DistributionCard(state: state),
                  const SizedBox(height: 24),
                  SectionHeader(
                    title: 'Laporan terbaru',
                    subtitle: 'Ketuk catatan untuk mengubahnya',
                    actionLabel: reports.isEmpty ? null : 'Lihat semua',
                    onAction: reports.isEmpty ? null : onOpenHistory,
                  ),
                  const SizedBox(height: 12),
                  if (reports.isEmpty)
                    EmptyState(
                      icon: Icons.spa_outlined,
                      title: 'Belum ada catatan',
                      message:
                          'Belum ada layanan yang dicatat di '
                          '${monthYearLabel(state.selectedMonth)}. '
                          'Tekan tombol Catat di bawah untuk mulai.',
                    )
                  else
                    ...reports.reversed
                        .take(4)
                        .map(
                          (report) => ReportCard(
                            state: state,
                            report: report,
                            onTap: () => onOpenReport(report),
                          ),
                        ),
                ]),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _HeroHeader extends StatelessWidget {
  const _HeroHeader({required this.state, required this.onOpenReport});

  final AppState state;
  final void Function(DailyReport? report) onOpenReport;

  String get _greeting {
    final hour = DateTime.now().hour;
    if (hour < 11) return 'Selamat pagi';
    if (hour < 15) return 'Selamat siang';
    if (hour < 18) return 'Selamat sore';
    return 'Selamat malam';
  }

  Future<void> _pickMonth(BuildContext context) async {
    final picked = await showMonthPicker(context, initial: state.selectedMonth);
    if (picked != null) {
      await state.selectMonth(picked);
    }
  }

  @override
  Widget build(BuildContext context) {
    final average = state.averagePerActiveDay;
    final averageLabel = average == 0
        ? '0'
        : average % 1 == 0
        ? average.toStringAsFixed(0)
        : average.toStringAsFixed(1);

    return ClipRRect(
      borderRadius: const BorderRadius.vertical(bottom: Radius.circular(34)),
      child: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              AppColors.primaryDark,
              AppColors.primary,
              AppColors.primaryLight,
            ],
          ),
        ),
        child: Stack(
          children: [
            Positioned(
              top: -90,
              right: -70,
              child: _GlowCircle(size: 250, opacity: 0.07),
            ),
            Positioned(
              bottom: -110,
              left: -60,
              child: _GlowCircle(size: 230, opacity: 0.05),
            ),
            Positioned(
              top: 110,
              right: 26,
              child: _GlowCircle(size: 64, opacity: 0.05),
            ),
            Padding(
              padding: EdgeInsets.fromLTRB(
                20,
                MediaQuery.paddingOf(context).top + 16,
                20,
                22,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const AppLogo(size: 44),
                      const SizedBox(width: 11),
                      const Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Djemari Massage',
                            style: TextStyle(
                              fontFamily: 'Poppins',
                              fontSize: 14.5,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                            ),
                          ),
                          Text(
                            'Catatan point harian',
                            style: TextStyle(
                              fontFamily: 'Poppins',
                              fontSize: 10,
                              color: Colors.white70,
                            ),
                          ),
                        ],
                      ),
                      const Spacer(),
                      IconButton(
                        onPressed: () => AppUpdateService.instance.check(
                          context,
                          force: true,
                        ),
                        tooltip: 'Cek pembaruan',
                        icon: const Icon(
                          Icons.sync_rounded,
                          color: Colors.white,
                          size: 20,
                        ),
                        style: IconButton.styleFrom(
                          backgroundColor: Colors.white.withValues(alpha: 0.12),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 22),
                  Text(
                    '$_greeting, ${state.ownerName} 👋',
                    style: TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 12,
                      fontWeight: FontWeight.w400,
                      color: Colors.white.withValues(alpha: 0.8),
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Sudah catat point hari ini?',
                    style: TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 22,
                      height: 1.2,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.5,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 16),
                  MonthSelectorBar(
                    month: state.selectedMonth,
                    dark: true,
                    canGoNext: state.selectedMonth.isBefore(
                      DateTime(DateTime.now().year, DateTime.now().month),
                    ),
                    onPrevious: state.goToPreviousMonth,
                    onNext: state.goToNextMonth,
                    onPick: () => _pickMonth(context),
                  ),
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 14,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.11),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.16),
                      ),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: _HeroStat(
                            value: '${state.totalServices}',
                            label: 'Total layanan',
                          ),
                        ),
                        _HeroDivider(),
                        Expanded(
                          child: _HeroStat(
                            value: '${state.activeDays}',
                            label: 'Hari aktif',
                          ),
                        ),
                        _HeroDivider(),
                        Expanded(
                          child: _HeroStat(
                            value: averageLabel,
                            label: 'Rata-rata/hari',
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  InkWell(
                    onTap: () {
                      if (!state.hasTodayReport) {
                        onOpenReport(null);
                      }
                    },
                    borderRadius: BorderRadius.circular(10),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 2),
                      child: Row(
                        children: [
                          Icon(
                            state.hasTodayReport
                                ? Icons.check_circle_rounded
                                : Icons.schedule_rounded,
                            size: 14,
                            color: Colors.white.withValues(alpha: 0.8),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            state.hasTodayReport
                                ? 'Hari ini sudah tercatat • '
                                      '${state.todayServices} layanan'
                                : 'Hari ini belum ada catatan • ketuk untuk mulai',
                            style: TextStyle(
                              fontFamily: 'Poppins',
                              fontSize: 10.5,
                              color: Colors.white.withValues(alpha: 0.82),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _GlowCircle extends StatelessWidget {
  const _GlowCircle({required this.size, required this.opacity});

  final double size;
  final double opacity;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: Colors.white.withValues(alpha: opacity),
      ),
    );
  }
}

class _HeroStat extends StatelessWidget {
  const _HeroStat({required this.value, required this.label});

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            fontFamily: 'Poppins',
            fontSize: 24,
            height: 1.1,
            fontWeight: FontWeight.w700,
            color: Colors.white,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontFamily: 'Poppins',
            fontSize: 9.5,
            color: Colors.white.withValues(alpha: 0.7),
          ),
        ),
      ],
    );
  }
}

class _HeroDivider extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      width: 1,
      height: 34,
      color: Colors.white.withValues(alpha: 0.16),
    );
  }
}

class _ActivityCard extends StatelessWidget {
  const _ActivityCard({required this.state});

  final AppState state;

  @override
  Widget build(BuildContext context) {
    final totals = state.dailyTotals;
    final hasData = state.totalServices > 0;

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Aktivitas harian',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Jumlah layanan per tanggal',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: AppColors.mint,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  '${state.totalServices} layanan',
                  style: const TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                    color: AppColors.primaryDark,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (!hasData)
            Container(
              height: 156,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: AppColors.bg,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.bar_chart_rounded,
                    size: 34,
                    color: AppColors.muted.withValues(alpha: 0.55),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Grafik muncul setelah ada catatan',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
            )
          else
            SizedBox(
              height: 164,
              child: _DailyBarChart(totals: totals, month: state.selectedMonth),
            ),
        ],
      ),
    );
  }
}

class _RevenueCard extends StatelessWidget {
  const _RevenueCard({required this.state});

  final AppState state;

  @override
  Widget build(BuildContext context) {
    final usages = state.revenueUsages
        .where((usage) => usage.qty > 0)
        .toList(growable: false);
    final hasMissingRate = usages.any((usage) => !usage.hasRate);

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Estimasi pendapatan',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Total point bulan ini × tarif rentang',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              TextButton.icon(
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const RevenueSettingsScreen(),
                  ),
                ),
                icon: const Icon(Icons.tune_rounded, size: 15),
                label: const Text('Atur'),
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  minimumSize: const Size(0, 30),
                  textStyle: const TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 10.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(14, 13, 14, 12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [AppColors.primaryDark, AppColors.primary],
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  formatRupiah(state.estimatedRevenue),
                  style: const TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 24,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.5,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 2.5,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(99),
                      ),
                      child: Text(
                        '${state.monthlyPoints} point bulan ini',
                        style: const TextStyle(
                          fontFamily: 'Poppins',
                          fontSize: 8.5,
                          fontWeight: FontWeight.w600,
                          color: Colors.white,
                        ),
                      ),
                    ),
                    const Spacer(),
                    Text(
                      'Hari ini ${formatRupiah(state.todayRevenue)}',
                      style: TextStyle(
                        fontFamily: 'Poppins',
                        fontSize: 9,
                        color: Colors.white.withValues(alpha: 0.82),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          if (usages.isNotEmpty) ...[
            const SizedBox(height: 14),
            const Divider(height: 1, color: AppColors.line),
            const SizedBox(height: 12),
            ...usages.map(
              (usage) => Padding(
                padding: const EdgeInsets.only(bottom: 9),
                child: Row(
                  children: [
                    Container(
                      width: 7,
                      height: 7,
                      decoration: BoxDecoration(
                        color: usage.type.color,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 7),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            usage.type.hasName
                                ? '${usage.type.code} · ${usage.type.name}'
                                : usage.type.code,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontFamily: 'Poppins',
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: AppColors.ink,
                            ),
                          ),
                          const SizedBox(height: 1),
                          Text(
                            usage.hasRate
                                ? '${usage.qty} point × ${formatRupiah(usage.rate)}'
                                : '${usage.qty} point · tarif belum diatur',
                            style: TextStyle(
                              fontFamily: 'Poppins',
                              fontSize: 8.5,
                              color: usage.hasRate
                                  ? AppColors.muted
                                  : AppColors.danger,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      usage.hasRate ? formatRupiah(usage.revenue) : '—',
                      style: TextStyle(
                        fontFamily: 'Poppins',
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: usage.hasRate
                            ? AppColors.primary
                            : AppColors.muted,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ] else ...[
            const SizedBox(height: 12),
            Text(
              'Belum ada layanan yang dicatat bulan ini.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
          if (hasMissingRate) ...[
            const SizedBox(height: 4),
            Text(
              'Ada treatment yang tarifnya belum diatur. Ketuk "Atur" '
              'untuk melengkapinya.',
              style: const TextStyle(
                fontFamily: 'Poppins',
                fontSize: 8.5,
                height: 1.45,
                color: AppColors.danger,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _DailyBarChart extends StatelessWidget {
  const _DailyBarChart({required this.totals, required this.month});

  final List<int> totals;
  final DateTime month;

  @override
  Widget build(BuildContext context) {
    final maxValue = totals.isEmpty
        ? 0
        : totals.reduce((a, b) => a > b ? a : b);
    final maxY = math.max(1, maxValue) + 2.0;
    final now = DateTime.now();
    final isCurrentMonth = month.year == now.year && month.month == now.month;

    return BarChart(
      BarChartData(
        maxY: maxY,
        minY: 0,
        alignment: BarChartAlignment.spaceAround,
        borderData: FlBorderData(show: false),
        gridData: FlGridData(
          show: true,
          drawVerticalLine: false,
          horizontalInterval: math.max(1, maxY / 3).toDouble(),
          getDrawingHorizontalLine: (value) => FlLine(
            color: AppColors.line.withValues(alpha: 0.7),
            strokeWidth: 1,
            dashArray: const [4, 4],
          ),
        ),
        titlesData: FlTitlesData(
          show: true,
          topTitles: const AxisTitles(
            sideTitles: SideTitles(showTitles: false),
          ),
          rightTitles: const AxisTitles(
            sideTitles: SideTitles(showTitles: false),
          ),
          leftTitles: const AxisTitles(
            sideTitles: SideTitles(showTitles: false),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 22,
              interval: 1,
              getTitlesWidget: (value, meta) {
                final day = value.toInt();
                final show = day == 1 || day == totals.length || day % 5 == 0;
                if (!show) return const SizedBox.shrink();
                return Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(
                    '$day',
                    style: const TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 8.5,
                      color: AppColors.muted,
                    ),
                  ),
                );
              },
            ),
          ),
        ),
        barTouchData: BarTouchData(
          enabled: true,
          touchTooltipData: BarTouchTooltipData(
            getTooltipColor: (_) => AppColors.ink,
            tooltipRoundedRadius: 10,
            tooltipPadding: const EdgeInsets.symmetric(
              horizontal: 10,
              vertical: 6,
            ),
            getTooltipItem: (group, groupIndex, rod, rodIndex) {
              return BarTooltipItem(
                'Tanggal ${group.x}\n',
                const TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 9,
                  color: Colors.white70,
                ),
                children: [
                  TextSpan(
                    text: '${rod.toY.toInt()} layanan',
                    style: const TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: Colors.white,
                    ),
                  ),
                ],
              );
            },
          ),
        ),
        barGroups: List.generate(totals.length, (index) {
          final day = index + 1;
          final isToday = isCurrentMonth && day == now.day;
          return BarChartGroupData(
            x: day,
            barRods: [
              BarChartRodData(
                toY: totals[index].toDouble(),
                width: 5.5,
                borderRadius: BorderRadius.circular(4),
                gradient: LinearGradient(
                  begin: Alignment.bottomCenter,
                  end: Alignment.topCenter,
                  colors: isToday
                      ? [AppColors.accent, AppColors.accentSoft]
                      : [AppColors.primary, AppColors.primaryLight],
                ),
              ),
            ],
          );
        }),
      ),
    );
  }
}

class _DistributionCard extends StatelessWidget {
  const _DistributionCard({required this.state});

  final AppState state;

  @override
  Widget build(BuildContext context) {
    final usages = state.topTypes.take(5).toList();
    final maxQty = usages.isEmpty ? 1 : usages.first.qty;

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Distribusi layanan',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Jenis yang paling sering dipakai',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              Container(
                width: 38,
                height: 38,
                decoration: const BoxDecoration(
                  color: AppColors.accentSoft,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.pie_chart_outline_rounded,
                  size: 20,
                  color: AppColors.inkSoft,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (usages.isEmpty)
            Text(
              'Belum ada layanan yang bisa dirangkum bulan ini.',
              style: Theme.of(context).textTheme.bodySmall,
            )
          else
            ...usages.map(
              (usage) => Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 8,
                          height: 8,
                          decoration: BoxDecoration(
                            color: usage.type.color,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 7),
                        Expanded(
                          child: Text(
                            usage.type.hasName
                                ? '${usage.type.code} · ${usage.type.name}'
                                : usage.type.code,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontFamily: 'Poppins',
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                              color: AppColors.ink,
                            ),
                          ),
                        ),
                        Text(
                          '${usage.qty}',
                          style: const TextStyle(
                            fontFamily: 'Poppins',
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: AppColors.primary,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 5),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(99),
                      child: LinearProgressIndicator(
                        value: usage.qty / maxQty,
                        minHeight: 6,
                        backgroundColor: AppColors.bg,
                        color: usage.type.color,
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
}
