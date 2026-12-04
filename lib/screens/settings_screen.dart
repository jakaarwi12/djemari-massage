import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../providers/app_state.dart';
import '../services/update_service.dart';
import '../theme/app_theme.dart';
import '../widgets/app_widgets.dart';
import 'service_types_screen.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  String _version = '...';

  @override
  void initState() {
    super.initState();
    PackageInfo.fromPlatform().then((info) {
      if (mounted) setState(() => _version = info.version);
    });
  }

  Future<void> _editOwner(AppState state) async {
    final controller = TextEditingController(text: state.ownerName);
    final result = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Nama pemilik'),
        content: TextField(
          controller: controller,
          autofocus: true,
          textCapitalization: TextCapitalization.words,
          decoration: const InputDecoration(hintText: 'Nama kamu'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () =>
                Navigator.pop(dialogContext, controller.text.trim()),
            child: const Text('Simpan'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (result != null && result.isNotEmpty) {
      await state.setOwnerName(result);
      if (mounted) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            const SnackBar(content: Text('Nama pemilik diperbarui.')),
          );
      }
    }
  }

  Future<void> _exportData(AppState state) async {
    try {
      final json = await state.exportJson();
      await Clipboard.setData(ClipboardData(text: json));
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text(
              'Cadangan JSON disalin ke clipboard. Tempel di catatan atau '
              'kirim ke dirimu sendiri.',
            ),
          ),
        );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(content: Text('Gagal mengekspor data: $error')),
        );
    }
  }

  Future<void> _resetData(AppState state) async {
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
            Icons.delete_forever_outlined,
            color: AppColors.danger,
            size: 28,
          ),
        ),
        title: const Text('Hapus semua catatan?'),
        content: const Text(
          'Semua catatan harian akan dihapus permanen. Jenis layanan dan '
          'pengaturan tetap disimpan.',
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
            child: const Text('Hapus semua'),
          ),
        ],
      ),
    );

    if (confirm != true) return;
    await state.resetReports();
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(content: Text('Semua catatan sudah dihapus.')),
      );
  }

  Future<void> _showAbout() async {
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        icon: const AppLogo(size: 58),
        title: const Text('Djemari Massage', textAlign: TextAlign.center),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Aplikasi catatan harian terapi pijat refleksi. Catat layanan '
              'per tanggal, lihat rekap per bulan, dan pantau jenis layanan '
              'favorit.',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: AppColors.mint,
                borderRadius: BorderRadius.circular(9),
              ),
              child: Text(
                'Versi $_version',
                style: const TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: AppColors.primaryDark,
                ),
              ),
            ),
          ],
        ),
        actionsAlignment: MainAxisAlignment.center,
        actions: [
          TextButton(
            onPressed: () => launchUrl(
              Uri.parse('https://github.com/$kRepoSlug'),
              mode: LaunchMode.externalApplication,
            ),
            child: const Text('Repositori'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Tutup'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark.copyWith(
        statusBarColor: Colors.transparent,
        systemNavigationBarColor: AppColors.bg,
        systemNavigationBarIconBrightness: Brightness.dark,
      ),
      child: SafeArea(
        bottom: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 150),
          children: [
            Text(
              'Pengaturan',
              style: Theme.of(context).textTheme.headlineMedium,
            ),
            const SizedBox(height: 3),
            Text(
              'Kelola data dan aplikasi Djemari Massage',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 18),
            _ProfileCard(
              name: state.ownerName,
              version: _version,
              onEdit: () => _editOwner(state),
            ),
            const SizedBox(height: 24),
            const _SectionLabel('Data catatan'),
            const SizedBox(height: 9),
            _SettingsTile(
              icon: Icons.category_rounded,
              iconColor: AppColors.primary,
              title: 'Jenis refleksi',
              subtitle: '${state.serviceTypes.length} jenis layanan',
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const ServiceTypesScreen()),
              ),
            ),
            _SettingsTile(
              icon: Icons.person_outline_rounded,
              iconColor: AppColors.accent,
              title: 'Nama pemilik',
              subtitle: state.ownerName,
              onTap: () => _editOwner(state),
            ),
            _SettingsTile(
              icon: Icons.ios_share_rounded,
              iconColor: AppColors.primaryLight,
              title: 'Ekspor data',
              subtitle: 'Salin cadangan JSON ke clipboard',
              onTap: () => _exportData(state),
            ),
            const SizedBox(height: 18),
            const _SectionLabel('Aplikasi'),
            const SizedBox(height: 9),
            _SettingsTile(
              icon: Icons.system_update_rounded,
              iconColor: AppColors.primary,
              title: 'Cek pembaruan',
              subtitle: 'Versi $_version terpasang',
              onTap: () =>
                  AppUpdateService.instance.check(context, force: true),
            ),
            _SettingsTile(
              icon: Icons.autorenew_rounded,
              iconColor: AppColors.primaryLight,
              title: 'Pembaruan otomatis',
              subtitle: 'Periksa versi baru saat aplikasi dibuka',
              trailing: Switch.adaptive(
                value: state.autoUpdate,
                activeTrackColor: AppColors.primary,
                onChanged: (value) => state.setAutoUpdate(value),
              ),
              onTap: () => state.setAutoUpdate(!state.autoUpdate),
            ),
            _SettingsTile(
              icon: Icons.info_outline_rounded,
              iconColor: AppColors.inkSoft,
              title: 'Tentang aplikasi',
              subtitle: 'Djemari Massage v$_version',
              onTap: _showAbout,
            ),
            const SizedBox(height: 18),
            const _SectionLabel('Zona berbahaya'),
            const SizedBox(height: 9),
            _SettingsTile(
              icon: Icons.delete_forever_outlined,
              iconColor: AppColors.danger,
              title: 'Hapus semua catatan',
              subtitle: 'Tindakan ini tidak bisa dibatalkan',
              titleColor: AppColors.danger,
              onTap: () => _resetData(state),
            ),
            const SizedBox(height: 28),
            Center(
              child: Column(
                children: [
                  const AppLogo(size: 34, showShadow: false),
                  const SizedBox(height: 8),
                  Text(
                    'Dibuat untuk Djemari Massage',
                    style: Theme.of(context).textTheme.bodySmall,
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

class _ProfileCard extends StatelessWidget {
  const _ProfileCard({
    required this.name,
    required this.version,
    required this.onEdit,
  });

  final String name;
  final String version;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(24),
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [AppColors.primaryDark, AppColors.primary],
          ),
        ),
        child: Stack(
          children: [
            Positioned(
              top: -50,
              right: -40,
              child: Container(
                width: 140,
                height: 140,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white.withValues(alpha: 0.06),
                ),
              ),
            ),
            Row(
              children: [
                const AppLogo(size: 58),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Djemari Massage',
                        style: TextStyle(
                          fontFamily: 'Poppins',
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Pemilik: $name',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontFamily: 'Poppins',
                          fontSize: 10.5,
                          color: Colors.white.withValues(alpha: 0.8),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(7),
                        ),
                        child: Text(
                          'Versi $version',
                          style: const TextStyle(
                            fontFamily: 'Poppins',
                            fontSize: 8.5,
                            fontWeight: FontWeight.w600,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: onEdit,
                  tooltip: 'Ubah nama',
                  icon: const Icon(
                    Icons.edit_rounded,
                    color: Colors.white,
                    size: 19,
                  ),
                  style: IconButton.styleFrom(
                    backgroundColor: Colors.white.withValues(alpha: 0.12),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    return Text(
      label.toUpperCase(),
      style: const TextStyle(
        fontFamily: 'Poppins',
        fontSize: 9.5,
        fontWeight: FontWeight.w600,
        letterSpacing: 1.1,
        color: AppColors.muted,
      ),
    );
  }
}

class _SettingsTile extends StatelessWidget {
  const _SettingsTile({
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.subtitle,
    this.trailing,
    this.onTap,
    this.titleColor,
  });

  final IconData icon;
  final Color iconColor;
  final String title;
  final String subtitle;
  final Widget? trailing;
  final VoidCallback? onTap;
  final Color? titleColor;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      margin: const EdgeInsets.only(bottom: 9),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
      onTap: onTap,
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: iconColor.withValues(alpha: 0.11),
              borderRadius: BorderRadius.circular(13),
            ),
            child: Icon(icon, size: 20, color: iconColor),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: titleColor ?? AppColors.ink,
                  ),
                ),
                const SizedBox(height: 1),
                Text(
                  subtitle,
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
          const SizedBox(width: 6),
          trailing ??
              const Icon(
                Icons.chevron_right_rounded,
                size: 20,
                color: AppColors.muted,
              ),
        ],
      ),
    );
  }
}
