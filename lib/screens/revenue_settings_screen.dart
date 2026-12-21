import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../models/revenue_config.dart';
import '../models/service_type.dart';
import '../providers/app_state.dart';
import '../theme/app_theme.dart';
import '../utils/currency.dart';
import '../utils/date_helper.dart';
import '../widgets/app_widgets.dart';

/// Halaman pengaturan tarif pendapatan.
///
/// Rumus: `pendapatan = total point bulan itu × tarif sesuai rentang point`.
/// Semua angka di sini bisa diubah pengguna kapan saja.
class RevenueSettingsScreen extends StatelessWidget {
  const RevenueSettingsScreen({super.key});

  Future<void> _editRates(
    BuildContext context,
    AppState state,
    ServiceType type,
  ) async {
    final result = await showDialog<List<int>>(
      context: context,
      builder: (_) => _RateDialog(
        type: type,
        rates: state.revenue.ratesFor(type.code),
        monthlyPoints: state.monthlyPoints,
      ),
    );
    if (result == null || !context.mounted) return;

    await state.setRevenueRates(type.code, result);
    if (!context.mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text('Tarif ${type.code} disimpan.')));
  }

  Future<void> _reset(BuildContext context, AppState state) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        icon: Container(
          width: 56,
          height: 56,
          decoration: const BoxDecoration(
            color: AppColors.accentSoft,
            shape: BoxShape.circle,
          ),
          child: const Icon(
            Icons.restore_rounded,
            color: AppColors.inkSoft,
            size: 28,
          ),
        ),
        title: const Text('Kembalikan tarif default?'),
        content: const Text(
          'Semua tarif yang sudah kamu ubah akan kembali ke tabel awal '
          'pemilik. Kamu bisa mengubahnya lagi kapan saja.',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 13, height: 1.5),
        ),
        actionsAlignment: MainAxisAlignment.center,
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Kembalikan'),
          ),
        ],
      ),
    );
    if (confirm != true) return;
    await state.resetRevenueRates();
    if (!context.mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(
          content: Text('Tarif pendapatan dikembalikan ke default.'),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final types = state.serviceTypes;
    final usageByCode = <String, RevenueUsage>{
      for (final usage in state.revenueUsages) usage.type.code: usage,
    };

    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(
        leading: IconButton(
          onPressed: () => Navigator.pop(context),
          icon: const Icon(Icons.arrow_back_rounded),
        ),
        title: const Text('Pendapatan'),
        actions: [
          IconButton(
            onPressed: () => _reset(context, state),
            tooltip: 'Kembalikan tarif default',
            icon: const Icon(Icons.restore_rounded),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 40),
        children: [
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.mintSoft,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: AppColors.primary.withValues(alpha: 0.12),
              ),
            ),
            child: const Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.tips_and_updates_outlined,
                  size: 18,
                  color: AppColors.primary,
                ),
                SizedBox(width: 9),
                Expanded(
                  child: Text(
                    'Rumus: total point sebulan menentukan rentang tarif '
                    '(0-59, 60-69, 70-79, 80-89, 90+). Rentang itu dipakai '
                    'untuk semua treatment. Ketuk salah satu treatment untuk '
                    'mengubah 5 tarifnya.',
                    style: TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 10.5,
                      height: 1.5,
                      color: AppColors.inkSoft,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          _SummaryCard(state: state),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: Text(
                  'Tarif per treatment',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
              Text(
                monthYearLabel(state.selectedMonth),
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ),
          const SizedBox(height: 10),
          if (types.isEmpty)
            const EmptyState(
              icon: Icons.category_outlined,
              title: 'Belum ada jenis',
              message:
                  'Tambahkan jenis treatment dulu supaya tarif pendapatannya '
                  'bisa diatur.',
            )
          else
            ...types.map((type) {
              final usage = usageByCode[type.code];
              final qty = usage?.qty ?? 0;
              final rates = state.revenue.ratesFor(type.code);
              return AppCard(
                margin: const EdgeInsets.only(bottom: 9),
                padding: const EdgeInsets.all(12),
                onTap: () => _editRates(context, state, type),
                child: Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: type.color.withValues(alpha: 0.13),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Text(
                        type.code,
                        style: TextStyle(
                          fontFamily: 'Poppins',
                          fontSize: type.code.length > 3 ? 9 : 12,
                          fontWeight: FontWeight.w700,
                          color: type.color,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            type.hasName ? type.name : type.code,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontFamily: 'Poppins',
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                              color: AppColors.ink,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            qty == 0
                                ? 'Belum dipakai bulan ini'
                                : '$qty point · rentang ${usage?.tierLabel ?? RevenueConfig.tierLabelFor(state.monthlyPoints)} · ${usage != null && usage.hasRate ? '${formatRupiah(usage.rate)}/point' : 'tarif belum diatur'}',
                            style: const TextStyle(
                              fontFamily: 'Poppins',
                              fontSize: 9.5,
                              color: AppColors.muted,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Wrap(
                            spacing: 5,
                            runSpacing: 4,
                            children: [
                              for (var i = 0; i < rates.length; i++)
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 6,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: AppColors.bg,
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: Text(
                                    '${kRevenueTierLabels[i]}: ${formatThousands(rates[i])}',
                                    style: const TextStyle(
                                      fontFamily: 'Poppins',
                                      fontSize: 8.5,
                                      color: AppColors.inkSoft,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          usage != null && usage.revenue > 0
                              ? formatRupiah(usage.revenue)
                              : '—',
                          style: const TextStyle(
                            fontFamily: 'Poppins',
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: AppColors.primary,
                          ),
                        ),
                        const SizedBox(height: 2),
                        const Icon(
                          Icons.edit_outlined,
                          size: 15,
                          color: AppColors.muted,
                        ),
                      ],
                    ),
                  ],
                ),
              );
            }),
        ],
      ),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({required this.state});

  final AppState state;

  @override
  Widget build(BuildContext context) {
    final points = state.monthlyPoints;

    return ClipRRect(
      borderRadius: BorderRadius.circular(22),
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [AppColors.primaryDark, AppColors.primary],
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(
                  Icons.payments_outlined,
                  size: 17,
                  color: Colors.white70,
                ),
                const SizedBox(width: 7),
                Text(
                  'Estimasi ${monthYearLabel(state.selectedMonth)}',
                  style: const TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 11,
                    color: Colors.white70,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              formatRupiah(state.estimatedRevenue),
              style: const TextStyle(
                fontFamily: 'Poppins',
                fontSize: 26,
                fontWeight: FontWeight.w700,
                letterSpacing: -0.6,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              '$points point bulan ini · '
              '${formatRupiah(state.todayRevenue)} hari ini',
              style: TextStyle(
                fontFamily: 'Poppins',
                fontSize: 9.5,
                height: 1.45,
                color: Colors.white.withValues(alpha: 0.75),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RateDialog extends StatefulWidget {
  const _RateDialog({
    required this.type,
    required this.rates,
    required this.monthlyPoints,
  });

  final ServiceType type;
  final List<int> rates;
  final int monthlyPoints;

  @override
  State<_RateDialog> createState() => _RateDialogState();
}

class _RateDialogState extends State<_RateDialog> {
  late final List<TextEditingController> _controllers;

  @override
  void initState() {
    super.initState();
    _controllers = List<TextEditingController>.generate(
      kRevenueTierLabels.length,
      (index) => TextEditingController(text: widget.rates[index].toString()),
    );
  }

  @override
  void dispose() {
    for (final controller in _controllers) {
      controller.dispose();
    }
    super.dispose();
  }

  void _submit() {
    final values = _controllers
        .map((controller) => parseRupiah(controller.text) ?? 0)
        .toList(growable: false);
    Navigator.pop(context, values);
  }

  @override
  Widget build(BuildContext context) {
    final points = widget.monthlyPoints;
    final tierIndex = RevenueConfig.tierIndexFor(points);

    return AlertDialog(
      title: Text('Tarif ${widget.type.code}'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              points > 0
                  ? 'Total bulan ini $points point → rentang '
                        '${kRevenueTierLabels[tierIndex]} dipakai untuk semua '
                        'treatment.'
                  : 'Belum ada point bulan ini. Isi tarif untuk tiap rentang.',
              style: const TextStyle(
                fontFamily: 'Poppins',
                fontSize: 10.5,
                height: 1.5,
                color: AppColors.muted,
              ),
            ),
            const SizedBox(height: 12),
            for (var i = 0; i < _controllers.length; i++) ...[
              TextField(
                controller: _controllers[i],
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                decoration: InputDecoration(
                  labelText: 'Rentang ${kRevenueTierLabels[i]}',
                  prefixText: 'Rp ',
                  hintText: '23550',
                  helperText: i == tierIndex && points > 0
                      ? 'Dipakai bulan ini'
                      : null,
                ),
              ),
              if (i < _controllers.length - 1) const SizedBox(height: 8),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Batal'),
        ),
        FilledButton(onPressed: _submit, child: const Text('Simpan')),
      ],
    );
  }
}
