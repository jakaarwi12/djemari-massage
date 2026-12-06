import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../providers/app_state.dart';
import '../services/auth_service.dart';
import '../services/update_service.dart';
import '../theme/app_theme.dart';
import '../utils/currency.dart';
import '../widgets/app_widgets.dart';
import 'revenue_settings_screen.dart';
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

  Future<void> _syncNow(AppState state) async {
    await state.refresh();
    if (!mounted) return;
    final error = state.syncError;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            error ?? 'Sinkronisasi selesai. Data sudah aman di cloud.',
          ),
        ),
      );
  }

  Future<void> _signOut() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        icon: Container(
          width: 56,
          height: 56,
          decoration: const BoxDecoration(
            color: AppColors.mint,
            shape: BoxShape.circle,
          ),
          child: const Icon(
            Icons.logout_rounded,
            color: AppColors.primary,
            size: 27,
          ),
        ),
        title: const Text('Keluar dari akun?'),
        content: const Text(
          'Data tetap tersimpan di Firebase. Masuk lagi dengan akun yang sama '
          'untuk melanjutkan.',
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
            child: const Text('Keluar'),
          ),
        ],
      ),
    );

    if (confirm != true) return;
    await AuthService.instance.signOut();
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
            const SizedBox(height: 12),
            _AccountCard(
              user: AuthService.instance.currentUser,
              cloudEnabled: state.cloudEnabled,
              syncing: state.syncing,
              syncError: state.syncError,
              lastSyncedAt: state.lastSyncedAt,
              onSync: () => _syncNow(state),
              onLogout: _signOut,
            ),
            const SizedBox(height: 24),
            const _SectionLabel('Data catatan'),
            const SizedBox(height: 9),
            _SettingsTile(
              icon: Icons.category_rounded,
              iconColor: AppColors.primary,
              title: 'Jenis treatment',
              subtitle: '${state.serviceTypes.length} jenis layanan',
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const ServiceTypesScreen()),
              ),
            ),
            _SettingsTile(
              icon: Icons.payments_outlined,
              iconColor: AppColors.accent,
              title: 'Pendapatan',
              subtitle:
                  '${formatRupiah(state.estimatedRevenue)} · atur tarif & rumus',
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const RevenueSettingsScreen(),
                ),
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

class _AccountCard extends StatelessWidget {
  const _AccountCard({
    required this.user,
    required this.cloudEnabled,
    required this.syncing,
    required this.syncError,
    required this.lastSyncedAt,
    required this.onSync,
    required this.onLogout,
  });

  final User? user;
  final bool cloudEnabled;
  final bool syncing;
  final String? syncError;
  final DateTime? lastSyncedAt;
  final Future<void> Function() onSync;
  final Future<void> Function() onLogout;

  @override
  Widget build(BuildContext context) {
    final name = (user?.displayName?.trim().isNotEmpty == true)
        ? user!.displayName!.trim()
        : (user?.email?.split('@').first ?? 'Pengguna Djemari');
    final email = user?.email ?? 'Mode lokal';
    final initial = name.isEmpty ? 'D' : name.substring(0, 1).toUpperCase();

    String status;
    Color statusColor;
    if (!cloudEnabled) {
      status = 'Mode lokal • belum tersambung Firebase';
      statusColor = AppColors.muted;
    } else if (syncing) {
      status = 'Menyinkronkan data...';
      statusColor = AppColors.accent;
    } else if (syncError != null) {
      status = syncError!;
      statusColor = AppColors.danger;
    } else if (lastSyncedAt != null) {
      final time = lastSyncedAt!;
      final hh = time.hour.toString().padLeft(2, '0');
      final mm = time.minute.toString().padLeft(2, '0');
      status = 'Tersinkron ke cloud • $hh:$mm';
      statusColor = AppColors.primary;
    } else {
      status = 'Siap tersinkron ke cloud';
      statusColor = AppColors.primary;
    }

    return AppCard(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 10),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: AppColors.mint,
                  shape: BoxShape.circle,
                  image: user?.photoURL != null
                      ? DecorationImage(
                          image: NetworkImage(user!.photoURL!),
                          fit: BoxFit.cover,
                        )
                      : null,
                ),
                alignment: Alignment.center,
                child: user?.photoURL == null
                    ? Text(
                        initial,
                        style: const TextStyle(
                          fontFamily: 'Poppins',
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                          color: AppColors.primaryDark,
                        ),
                      )
                    : null,
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontFamily: 'Poppins',
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: AppColors.ink,
                      ),
                    ),
                    const SizedBox(height: 1),
                    Text(
                      email,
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
              if (cloudEnabled)
                Container(
                  width: 9,
                  height: 9,
                  decoration: BoxDecoration(
                    color: statusColor,
                    shape: BoxShape.circle,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 9),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
            decoration: BoxDecoration(
              color: statusColor.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(
              children: [
                Icon(
                  cloudEnabled
                      ? (syncError != null
                            ? Icons.cloud_off_rounded
                            : Icons.cloud_done_rounded)
                      : Icons.phone_android_rounded,
                  size: 14,
                  color: statusColor,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    status,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 9,
                      height: 1.35,
                      color: statusColor,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 2),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              if (cloudEnabled)
                TextButton.icon(
                  onPressed: syncing ? null : () => onSync(),
                  icon: const Icon(Icons.sync_rounded, size: 16),
                  label: const Text('Sinkron'),
                  style: TextButton.styleFrom(
                    minimumSize: const Size(0, 34),
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                  ),
                ),
              if (user != null)
                TextButton.icon(
                  onPressed: () => onLogout(),
                  icon: const Icon(
                    Icons.logout_rounded,
                    size: 15,
                    color: AppColors.danger,
                  ),
                  label: const Text(
                    'Keluar',
                    style: TextStyle(color: AppColors.danger),
                  ),
                  style: TextButton.styleFrom(
                    minimumSize: const Size(0, 34),
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                  ),
                ),
            ],
          ),
        ],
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
