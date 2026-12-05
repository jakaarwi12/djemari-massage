import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../models/service_type.dart';
import '../providers/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/app_widgets.dart';

class ServiceTypesScreen extends StatelessWidget {
  const ServiceTypesScreen({super.key});

  Future<void> _openEditor(
    BuildContext context,
    AppState state, {
    ServiceType? existing,
  }) async {
    final result = await showDialog<ServiceType>(
      context: context,
      builder: (_) => _ServiceTypeDialog(
        existing: existing,
        suggestedOrder: existing?.sortOrder ?? state.serviceTypes.length,
        existingCodes: state.serviceTypes
            .map((type) => type.code)
            .toList(growable: false),
      ),
    );
    if (result == null || !context.mounted) return;

    try {
      if (existing == null) {
        await state.addServiceType(
          code: result.code,
          name: result.name,
          color: result.color,
        );
      } else {
        await state.updateServiceType(result);
      }
      if (!context.mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              existing == null
                  ? 'Jenis "${result.code}" ditambahkan.'
                  : 'Jenis "${result.code}" diperbarui.',
            ),
          ),
        );
    } on AppException catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(error.message)));
    } catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(content: Text('Gagal menyimpan jenis layanan: $error')),
        );
    }
  }

  Future<void> _delete(
    BuildContext context,
    AppState state,
    ServiceType type,
  ) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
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
        title: Text('Hapus jenis "${type.code}"?'),
        content: const Text(
          'Jenis ini tidak akan muncul lagi di form catatan. Catatan lama '
          'yang memakai kode ini tetap tersimpan, tetapi tampil dengan warna '
          'netral.',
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
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.danger,
              minimumSize: const Size(0, 44),
            ),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );

    if (confirm != true) return;
    await state.deleteServiceType(type);
    if (!context.mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text('Jenis "${type.code}" dihapus.')));
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final types = state.serviceTypes;
    final usage = state.typeTotals;

    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(
        leading: IconButton(
          onPressed: () => Navigator.pop(context),
          icon: const Icon(Icons.arrow_back_rounded),
        ),
        title: const Text('Jenis treatment'),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openEditor(context, state),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add_rounded),
        label: const Text(
          'Tambah jenis',
          style: TextStyle(fontFamily: 'Poppins', fontWeight: FontWeight.w600),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 110),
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
                    'Kode singkatan inilah yang muncul di form catatan. '
                    'Kamu bisa menambah jenis baru, mengganti nama, warna, '
                    'atau menghapus yang tidak dipakai.',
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
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: Text(
                  '${types.length} jenis layanan',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
              Text(
                'Dipakai bulan ini',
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
                  'Tambahkan jenis treatment dengan tombol di bawah agar bisa '
                  'dipilih saat mencatat.',
            )
          else
            ...types.map(
              (type) => AppCard(
                margin: const EdgeInsets.only(bottom: 9),
                padding: const EdgeInsets.all(12),
                onTap: () => _openEditor(context, state, existing: type),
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
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: AppColors.ink,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            type.hasName
                                ? 'Kode ${type.code} • '
                                      '${usage[type.code] ?? 0} layanan bulan ini'
                                : '${usage[type.code] ?? 0} layanan bulan ini',
                            style: const TextStyle(
                              fontFamily: 'Poppins',
                              fontSize: 9.5,
                              color: AppColors.muted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: () =>
                          _openEditor(context, state, existing: type),
                      tooltip: 'Ubah',
                      icon: const Icon(
                        Icons.edit_outlined,
                        size: 19,
                        color: AppColors.muted,
                      ),
                    ),
                    IconButton(
                      onPressed: () => _delete(context, state, type),
                      tooltip: 'Hapus',
                      icon: const Icon(
                        Icons.delete_outline_rounded,
                        size: 19,
                        color: AppColors.danger,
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

class _ServiceTypeDialog extends StatefulWidget {
  const _ServiceTypeDialog({
    this.existing,
    required this.suggestedOrder,
    required this.existingCodes,
  });

  final ServiceType? existing;
  final int suggestedOrder;
  final List<String> existingCodes;

  @override
  State<_ServiceTypeDialog> createState() => _ServiceTypeDialogState();
}

class _ServiceTypeDialogState extends State<_ServiceTypeDialog> {
  late final TextEditingController _codeController;
  late final TextEditingController _nameController;
  late Color _color;
  String? _error;

  @override
  void initState() {
    super.initState();
    _codeController = TextEditingController(text: widget.existing?.code ?? '');
    _nameController = TextEditingController(text: widget.existing?.name ?? '');
    _color =
        widget.existing?.color ??
        AppColors.servicePalette[widget.suggestedOrder %
            AppColors.servicePalette.length];
  }

  @override
  void dispose() {
    _codeController.dispose();
    _nameController.dispose();
    super.dispose();
  }

  void _submit() {
    final code = _codeController.text.trim().toUpperCase();
    if (code.isEmpty) {
      setState(() => _error = 'Kode tidak boleh kosong.');
      return;
    }
    if (code.length > 6) {
      setState(() => _error = 'Kode maksimal 6 karakter.');
      return;
    }
    final duplicate =
        widget.existingCodes.any((value) => value == code) &&
        code != widget.existing?.code;
    if (duplicate) {
      setState(() => _error = 'Kode "$code" sudah dipakai.');
      return;
    }

    Navigator.pop(
      context,
      ServiceType(
        id: widget.existing?.id,
        code: code,
        name: _nameController.text.trim(),
        color: _color,
        sortOrder: widget.existing?.sortOrder ?? widget.suggestedOrder,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(
        widget.existing == null ? 'Tambah jenis layanan' : 'Ubah jenis layanan',
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 50,
                  height: 50,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: _color.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Text(
                    _codeController.text.trim().isEmpty
                        ? '?'
                        : _codeController.text.trim().toUpperCase(),
                    style: TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: _color,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextField(
                    controller: _codeController,
                    autofocus: true,
                    textCapitalization: TextCapitalization.characters,
                    maxLength: 6,
                    inputFormatters: [
                      FilteringTextInputFormatter.allow(
                        RegExp(r'[A-Za-z0-9+._-]'),
                      ),
                      TextInputFormatter.withFunction(
                        (oldValue, newValue) => newValue.copyWith(
                          text: newValue.text.toUpperCase(),
                        ),
                      ),
                    ],
                    onChanged: (_) => setState(() => _error = null),
                    decoration: const InputDecoration(
                      labelText: 'Kode',
                      hintText: 'RF60',
                      counterText: '',
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _nameController,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(
                labelText: 'Nama lengkap (opsional)',
                hintText: 'Refleksi 60 menit',
              ),
            ),
            const SizedBox(height: 14),
            const Text(
              'Warna label',
              style: TextStyle(
                fontFamily: 'Poppins',
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: AppColors.inkSoft,
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: AppColors.servicePalette.map((color) {
                final selected = color.toARGB32() == _color.toARGB32();
                return InkWell(
                  onTap: () => setState(() => _color = color),
                  borderRadius: BorderRadius.circular(99),
                  child: Container(
                    width: 30,
                    height: 30,
                    decoration: BoxDecoration(
                      color: color,
                      shape: BoxShape.circle,
                      border: selected
                          ? Border.all(color: AppColors.ink, width: 2.5)
                          : null,
                    ),
                    child: selected
                        ? const Icon(
                            Icons.check_rounded,
                            size: 15,
                            color: Colors.white,
                          )
                        : null,
                  ),
                );
              }).toList(),
            ),
            if (_error != null) ...[
              const SizedBox(height: 10),
              Text(
                _error!,
                style: const TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 10.5,
                  color: AppColors.danger,
                ),
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Batal'),
        ),
        FilledButton(
          onPressed: _submit,
          child: Text(widget.existing == null ? 'Tambah' : 'Simpan'),
        ),
      ],
    );
  }
}
