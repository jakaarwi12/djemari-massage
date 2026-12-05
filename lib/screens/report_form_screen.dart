import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../models/daily_report.dart';
import '../models/service_type.dart';
import '../providers/app_state.dart';
import '../theme/app_theme.dart';
import '../utils/date_helper.dart';
import '../widgets/app_widgets.dart';

class ReportFormScreen extends StatefulWidget {
  const ReportFormScreen({super.key, this.initialDate, this.initialReport});

  final DateTime? initialDate;
  final DailyReport? initialReport;

  @override
  State<ReportFormScreen> createState() => _ReportFormScreenState();
}

class _ReportFormScreenState extends State<ReportFormScreen> {
  final TextEditingController _noteController = TextEditingController();

  late DateTime _date;
  Map<String, int> _items = {};
  int? _reportId;
  bool _loading = true;
  bool _saving = false;

  int get _totalQty => _items.values.fold(0, (total, qty) => total + qty);

  bool get _hasContent =>
      _items.isNotEmpty || _noteController.text.trim().isNotEmpty;

  @override
  void initState() {
    super.initState();
    _date = widget.initialReport?.date ?? widget.initialDate ?? DateTime.now();

    final initial = widget.initialReport;
    if (initial != null) {
      _items = Map<String, int>.from(initial.items);
      _noteController.text = initial.note;
      _reportId = initial.id;
      _loading = false;
    } else {
      _loadDate(_date, initial: true);
    }
  }

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _loadDate(DateTime date, {bool initial = false}) async {
    final state = context.read<AppState>();
    setState(() {
      _loading = true;
      _date = date;
      _items = {};
      _reportId = null;
    });
    _noteController.clear();

    try {
      final report = await state.findReport(date);
      if (!mounted) return;
      setState(() {
        if (report != null) {
          _items = Map<String, int>.from(report.items);
          _noteController.text = report.note;
          _reportId = report.id;
        }
        _loading = false;
      });
      if (report != null && !initial && mounted) {
        _showSnack('Catatan tanggal ini sudah ada dan dimuat.');
      }
    } catch (error) {
      if (!mounted) return;
      setState(() => _loading = false);
      _showSnack('Gagal memuat catatan: $error');
    }
  }

  Future<void> _pickDate() async {
    if (_loading) return;

    if (_hasContent) {
      final replace = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('Ganti tanggal?'),
          content: const Text(
            'Layanan yang sudah dipilih dan catatan yang sedang diketik '
            'akan diganti dengan catatan tanggal baru.',
            style: TextStyle(fontSize: 13, height: 1.5),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Batal'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Ganti'),
            ),
          ],
        ),
      );
      if (replace != true) return;
    }

    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _date.isAfter(now) ? now : _date,
      firstDate: DateTime(2020),
      lastDate: now,
      locale: const Locale('id', 'ID'),
      helpText: 'Pilih tanggal catatan',
      cancelText: 'Batal',
      confirmText: 'Pilih',
    );

    if (picked == null || isSameDay(picked, _date)) return;
    await _loadDate(picked);
  }

  void _add(ServiceType type) {
    setState(() {
      _items[type.code] = (_items[type.code] ?? 0) + 1;
    });
    HapticFeedback.lightImpact();
  }

  void _remove(ServiceType type) {
    final qty = _items[type.code] ?? 0;
    if (qty <= 0) return;
    setState(() {
      if (qty <= 1) {
        _items.remove(type.code);
      } else {
        _items[type.code] = qty - 1;
      }
    });
    HapticFeedback.selectionClick();
  }

  Future<void> _save() async {
    if (_totalQty == 0 || _saving) {
      _showSnack('Pilih minimal satu layanan terlebih dahulu.');
      return;
    }

    setState(() => _saving = true);
    try {
      await context.read<AppState>().saveReport(
        DailyReport(
          id: _reportId,
          date: _date,
          note: _noteController.text.trim(),
          items: Map<String, int>.from(_items),
        ),
      );
      if (!mounted) return;
      Navigator.pop(context, 'saved');
    } catch (error) {
      if (!mounted) return;
      setState(() => _saving = false);
      _showSnack('Gagal menyimpan catatan: $error');
    }
  }

  Future<void> _delete() async {
    final id = _reportId;
    if (id == null || _saving) return;

    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Hapus catatan ini?'),
        content: Text(
          'Catatan tanggal ${_date.day} ${monthYearLabel(_date)} '
          'akan dihapus permanen.',
          style: const TextStyle(fontSize: 13, height: 1.5),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            style: FilledButton.styleFrom(backgroundColor: AppColors.danger),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (confirm != true) return;

    setState(() => _saving = true);
    try {
      await context.read<AppState>().deleteReport(
        DailyReport(id: id, date: _date, items: _items),
      );
      if (!mounted) return;
      Navigator.pop(context, 'deleted');
    } catch (error) {
      if (!mounted) return;
      setState(() => _saving = false);
      _showSnack('Gagal menghapus catatan: $error');
    }
  }

  void _showSnack(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final types = state.serviceTypes;

    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(
        leading: IconButton(
          onPressed: () => Navigator.pop(context),
          icon: const Icon(Icons.arrow_back_rounded),
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              _reportId == null ? 'Catat layanan' : 'Ubah catatan',
              style: const TextStyle(
                fontFamily: 'Poppins',
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: AppColors.ink,
              ),
            ),
            Text(
              monthYearLabel(_date),
              style: const TextStyle(
                fontFamily: 'Poppins',
                fontSize: 10,
                fontWeight: FontWeight.w400,
                color: AppColors.muted,
              ),
            ),
          ],
        ),
        actions: [
          if (_reportId != null)
            IconButton(
              onPressed: _saving ? null : _delete,
              tooltip: 'Hapus catatan',
              icon: const Icon(
                Icons.delete_outline_rounded,
                color: AppColors.danger,
              ),
            ),
          const SizedBox(width: 4),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 120),
              children: [
                AppCard(
                  onTap: _pickDate,
                  padding: const EdgeInsets.all(14),
                  child: Row(
                    children: [
                      Container(
                        width: 44,
                        height: 44,
                        decoration: const BoxDecoration(
                          color: AppColors.mint,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.calendar_today_rounded,
                          size: 20,
                          color: AppColors.primary,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Tanggal catatan',
                              style: TextStyle(
                                fontFamily: 'Poppins',
                                fontSize: 10,
                                color: AppColors.muted,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '${shortWeekday(_date)}, ${_date.day} '
                              '${longMonth(_date)} ${_date.year}',
                              style: const TextStyle(
                                fontFamily: 'Poppins',
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: AppColors.ink,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (isSameDay(_date, DateTime.now()))
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.accentSoft,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Text(
                            'Hari ini',
                            style: TextStyle(
                              fontFamily: 'Poppins',
                              fontSize: 9,
                              fontWeight: FontWeight.w600,
                              color: AppColors.inkSoft,
                            ),
                          ),
                        )
                      else
                        const Icon(
                          Icons.edit_calendar_rounded,
                          size: 20,
                          color: AppColors.muted,
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Pilih layanan',
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: _totalQty == 0 ? AppColors.bg : AppColors.mint,
                        borderRadius: BorderRadius.circular(9),
                      ),
                      child: Text(
                        '$_totalQty layanan',
                        style: TextStyle(
                          fontFamily: 'Poppins',
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                          color: _totalQty == 0
                              ? AppColors.muted
                              : AppColors.primaryDark,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  'Ketuk kartu untuk menambah. Gunakan − / + untuk mengatur jumlah.',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(height: 12),
                if (types.isEmpty)
                  const EmptyState(
                    icon: Icons.category_outlined,
                    title: 'Belum ada jenis layanan',
                    message:
                        'Tambahkan jenis treatment di Pengaturan terlebih dahulu.',
                  )
                else
                  GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: types.length,
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          mainAxisSpacing: 9,
                          crossAxisSpacing: 9,
                          childAspectRatio: 2.35,
                        ),
                    itemBuilder: (context, index) {
                      final type = types[index];
                      return _ServiceTile(
                        type: type,
                        qty: _items[type.code] ?? 0,
                        onAdd: () => _add(type),
                        onRemove: () => _remove(type),
                      );
                    },
                  ),
                const SizedBox(height: 20),
                Text(
                  'Catatan (opsional)',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: _noteController,
                  minLines: 2,
                  maxLines: 4,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: const InputDecoration(
                    hintText:
                        'Contoh: pelanggan minta fokus kaki dan punggung...',
                  ),
                ),
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.mintSoft,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: AppColors.primary.withValues(alpha: 0.12),
                    ),
                  ),
                  child: const Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        Icons.lightbulb_outline_rounded,
                        size: 17,
                        color: AppColors.primary,
                      ),
                      SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Satu tanggal menyimpan satu catatan. '
                          'Menyimpan ulang di tanggal yang sama akan '
                          'memperbarui catatan tersebut.',
                          style: TextStyle(
                            fontFamily: 'Poppins',
                            fontSize: 10.5,
                            height: 1.45,
                            color: AppColors.inkSoft,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
      bottomNavigationBar: _loading
          ? null
          : Container(
              decoration: BoxDecoration(
                color: Colors.white,
                boxShadow: [
                  BoxShadow(
                    color: AppColors.ink.withValues(alpha: 0.06),
                    blurRadius: 24,
                    offset: const Offset(0, -6),
                  ),
                ],
              ),
              padding: EdgeInsets.fromLTRB(
                16,
                12,
                16,
                12 + MediaQuery.paddingOf(context).bottom,
              ),
              child: Row(
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        '$_totalQty layanan',
                        style: const TextStyle(
                          fontFamily: 'Poppins',
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: AppColors.ink,
                        ),
                      ),
                      Text(
                        '${_items.length} jenis dipilih',
                        style: const TextStyle(
                          fontFamily: 'Poppins',
                          fontSize: 9.5,
                          color: AppColors.muted,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: _totalQty == 0 || _saving ? null : _save,
                      icon: _saving
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Icon(Icons.check_rounded, size: 19),
                      label: Text(
                        _reportId == null
                            ? 'Simpan catatan'
                            : 'Perbarui catatan',
                      ),
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}

class _ServiceTile extends StatelessWidget {
  const _ServiceTile({
    required this.type,
    required this.qty,
    required this.onAdd,
    required this.onRemove,
  });

  final ServiceType type;
  final int qty;
  final VoidCallback onAdd;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final active = qty > 0;
    final radius = BorderRadius.circular(18);

    return AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      decoration: BoxDecoration(
        color: active ? type.color.withValues(alpha: 0.08) : Colors.white,
        borderRadius: radius,
        border: Border.all(
          color: active ? type.color.withValues(alpha: 0.45) : AppColors.line,
          width: active ? 1.4 : 1,
        ),
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: radius,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onAdd,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 8),
            child: Row(
              children: [
                Container(
                  width: 32,
                  height: 32,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: type.color.withValues(alpha: 0.14),
                    shape: BoxShape.circle,
                  ),
                  child: Text(
                    type.code,
                    maxLines: 1,
                    style: TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: type.code.length > 3 ? 7.5 : 9.5,
                      fontWeight: FontWeight.w700,
                      color: type.color,
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        type.code,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontFamily: 'Poppins',
                          fontSize: 11.5,
                          height: 1.2,
                          fontWeight: FontWeight.w600,
                          color: AppColors.ink,
                        ),
                      ),
                      if (type.hasName)
                        Text(
                          type.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontFamily: 'Poppins',
                            fontSize: 7.5,
                            color: AppColors.muted,
                          ),
                        ),
                    ],
                  ),
                ),
                if (qty == 0)
                  _StepButton(
                    icon: Icons.add_rounded,
                    color: type.color,
                    onTap: onAdd,
                  )
                else
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _StepButton(
                        icon: Icons.remove_rounded,
                        color: type.color,
                        onTap: onRemove,
                        subtle: true,
                      ),
                      SizedBox(
                        width: 18,
                        child: Text(
                          '$qty',
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontFamily: 'Poppins',
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: AppColors.ink,
                          ),
                        ),
                      ),
                      _StepButton(
                        icon: Icons.add_rounded,
                        color: type.color,
                        onTap: onAdd,
                      ),
                    ],
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _StepButton extends StatelessWidget {
  const _StepButton({
    required this.icon,
    required this.color,
    required this.onTap,
    this.subtle = false,
  });

  final IconData icon;
  final Color color;
  final VoidCallback onTap;
  final bool subtle;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(99),
      child: Container(
        width: 23,
        height: 23,
        decoration: BoxDecoration(
          color: subtle ? color.withValues(alpha: 0.1) : color,
          shape: BoxShape.circle,
        ),
        child: Icon(icon, size: 14, color: subtle ? color : Colors.white),
      ),
    );
  }
}
