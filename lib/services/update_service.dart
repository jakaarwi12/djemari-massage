// ignore_for_file: avoid_print
import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kIsWeb, TargetPlatform;
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:open_filex/open_filex.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:path_provider/path_provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../theme/app_theme.dart';

const String kRepoSlug = 'jakaarwi12/djemari-massage';
const String kReleaseApi =
    'https://api.github.com/repos/$kRepoSlug/releases/latest';
const String kManifestUrl =
    'https://raw.githubusercontent.com/$kRepoSlug/main/version.json';
const String kReleasesPage = 'https://github.com/$kRepoSlug/releases/latest';
const String kFallbackApkUrl =
    'https://github.com/$kRepoSlug/releases/latest/download/djemari-massage.apk';

const Duration _minCheckInterval = Duration(minutes: 30);

class UpdateInfo {
  const UpdateInfo({
    required this.version,
    required this.apkUrl,
    required this.changelog,
  });

  final String version;
  final String apkUrl;
  final String changelog;

  factory UpdateInfo.fromJson(Map<String, dynamic> data) {
    final version = (data['version'] ?? '').toString().trim().replaceFirst(
      RegExp(r'^v'),
      '',
    );
    final url = (data['url'] ?? '').toString().trim();
    return UpdateInfo(
      version: version,
      apkUrl: url.isEmpty ? kFallbackApkUrl : url,
      changelog: (data['changelog'] ?? 'Pembaruan terbaru Djemari Massage.')
          .toString()
          .trim(),
    );
  }
}

/// Membandingkan dua versi semver sederhana (`1.0.0`, `1.10.2+4`, `v1.8`).
bool isNewerVersion(String latest, String current) {
  int parsePart(String value) =>
      int.tryParse(value.trim().replaceAll(RegExp(r'[^0-9]'), '')) ?? 0;

  List<int> split(String version) {
    final core = version
        .trim()
        .replaceFirst(RegExp(r'^v'), '')
        .split('+')
        .first;
    return core.split('.').map(parsePart).toList();
  }

  final a = split(latest);
  final b = split(current);
  final length = a.length > b.length ? a.length : b.length;
  for (var i = 0; i < length; i++) {
    final x = i < a.length ? a[i] : 0;
    final y = i < b.length ? b[i] : 0;
    if (x != y) return x > y;
  }
  return false;
}

/// Pemeriksa pembaruan berbasis GitHub Releases.
///
/// Sumber utama: GitHub API (repo publik). Cadangan: `version.json` di branch
/// main, sehingga aplikasi tetap bisa mengecek bila API terkena rate limit.
class AppUpdateService {
  AppUpdateService._();

  static final AppUpdateService instance = AppUpdateService._();

  DateTime? _lastCheck;
  bool _checking = false;
  bool _dialogOpen = false;

  Future<void> check(
    BuildContext context, {
    bool force = false,
    bool silent = false,
  }) async {
    if (!context.mounted || _checking || _dialogOpen) return;

    final now = DateTime.now();
    if (!force &&
        _lastCheck != null &&
        now.difference(_lastCheck!) < _minCheckInterval) {
      return;
    }

    _checking = true;
    _lastCheck = now;

    try {
      final current = await _currentVersion();
      if (current == null || current.isEmpty) {
        if (force && context.mounted) {
          _showSnack(context, 'Versi aplikasi tidak bisa dibaca.');
        }
        return;
      }

      final info = await _fetchLatestInfo();
      if (info == null || info.version.isEmpty) {
        if (force && context.mounted) {
          _showSnack(
            context,
            'Tidak bisa memeriksa pembaruan. Periksa koneksi internet.',
          );
        }
        return;
      }

      if (!isNewerVersion(info.version, current)) {
        if (force && context.mounted) {
          _showSnack(context, 'Kamu sudah memakai versi terbaru (v$current).');
        }
        return;
      }

      if (!context.mounted) return;
      await _showUpdateDialog(context, info, current);
    } catch (error) {
      debugPrint('⚠️ Gagal memeriksa pembaruan: $error');
      if (force && context.mounted) {
        _showSnack(context, 'Gagal memeriksa pembaruan: $error');
      }
    } finally {
      _checking = false;
    }
  }

  Future<String?> _currentVersion() async {
    try {
      final info = await PackageInfo.fromPlatform();
      return info.version.trim();
    } catch (error) {
      debugPrint('⚠️ Gagal membaca versi aplikasi: $error');
      return null;
    }
  }

  Future<UpdateInfo?> _fetchLatestInfo() async {
    final fromApi = await _fetchFromApi();
    if (fromApi != null) return fromApi;
    return _fetchFromManifest();
  }

  Future<UpdateInfo?> _fetchFromApi() async {
    try {
      final response = await http
          .get(
            Uri.parse(kReleaseApi),
            headers: const {
              'Accept': 'application/vnd.github+json',
              'User-Agent': 'DjemariMassage',
            },
          )
          .timeout(const Duration(seconds: 12));

      if (response.statusCode != 200) {
        debugPrint(
          'ℹ️ GitHub API status ${response.statusCode}, memakai manifest.',
        );
        return null;
      }

      final decoded = jsonDecode(response.body);
      if (decoded is! Map<String, dynamic>) return null;

      final tag = (decoded['tag_name'] ?? '').toString().trim();
      final version = tag.replaceFirst(RegExp(r'^v'), '');
      if (version.isEmpty) return null;

      var apkUrl = kFallbackApkUrl;
      final assets = decoded['assets'];
      if (assets is List) {
        for (final asset in assets) {
          if (asset is! Map) continue;
          final name = (asset['name'] ?? '').toString().toLowerCase();
          final url = (asset['browser_download_url'] ?? '').toString();
          if (name.endsWith('.apk') && url.isNotEmpty) {
            apkUrl = url;
            break;
          }
        }
      }

      return UpdateInfo(
        version: version,
        apkUrl: apkUrl,
        changelog: (decoded['body'] ?? 'Pembaruan terbaru Djemari Massage.')
            .toString()
            .trim(),
      );
    } catch (error) {
      debugPrint('ℹ️ GitHub API tidak tersedia: $error');
      return null;
    }
  }

  Future<UpdateInfo?> _fetchFromManifest() async {
    try {
      final response = await http
          .get(
            Uri.parse(
              '$kManifestUrl?t=${DateTime.now().millisecondsSinceEpoch}',
            ),
            headers: const {'User-Agent': 'DjemariMassage'},
          )
          .timeout(const Duration(seconds: 12));

      if (response.statusCode != 200) return null;
      final decoded = jsonDecode(response.body);
      if (decoded is! Map<String, dynamic>) return null;
      final info = UpdateInfo.fromJson(decoded);
      return info.version.isEmpty ? null : info;
    } catch (error) {
      debugPrint('⚠️ Manifest pembaruan tidak bisa dibaca: $error');
      return null;
    }
  }

  Future<void> _showUpdateDialog(
    BuildContext context,
    UpdateInfo info,
    String current,
  ) async {
    _dialogOpen = true;
    final isAndroid =
        !kIsWeb && defaultTargetPlatform == TargetPlatform.android;
    final scheme = Theme.of(context).colorScheme;

    final action = await showDialog<String>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return AlertDialog(
          icon: Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              color: scheme.primaryContainer,
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.system_update_rounded,
              size: 34,
              color: scheme.primary,
            ),
          ),
          title: const Text('Pembaruan tersedia', textAlign: TextAlign.center),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Versi ${info.version} sudah dirilis. Kamu memakai versi '
                '$current.',
                style: const TextStyle(fontSize: 13, height: 1.5),
              ),
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                constraints: const BoxConstraints(maxHeight: 170),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.bg,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: SingleChildScrollView(
                  child: Text(
                    info.changelog,
                    style: const TextStyle(
                      fontSize: 12,
                      height: 1.5,
                      color: AppColors.inkSoft,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                isAndroid
                    ? 'APK akan diunduh lalu kamu diminta memasangnya. '
                          'Izinkan "Instal aplikasi tidak dikenal" bila diminta.'
                    : 'Buka halaman rilis untuk mengunduh versi terbaru.',
                style: const TextStyle(
                  fontSize: 11.5,
                  height: 1.45,
                  color: AppColors.muted,
                ),
              ),
            ],
          ),
          actionsAlignment: MainAxisAlignment.center,
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop('later'),
              child: const Text('Nanti'),
            ),
            FilledButton.icon(
              onPressed: () => Navigator.of(dialogContext).pop('update'),
              icon: const Icon(Icons.download_rounded, size: 18),
              label: const Text('Perbarui'),
            ),
          ],
        );
      },
    );

    _dialogOpen = false;
    if (action != 'update' || !context.mounted) return;

    if (isAndroid) {
      await _downloadAndInstall(context, info);
      return;
    }

    final target = info.apkUrl.isNotEmpty ? info.apkUrl : kReleasesPage;
    final opened = await launchUrl(
      Uri.parse(target),
      mode: LaunchMode.externalApplication,
    );
    if (!opened && context.mounted) {
      _showSnack(context, 'Tidak bisa membuka tautan pembaruan.');
    }
  }

  Future<void> _downloadAndInstall(
    BuildContext context,
    UpdateInfo info,
  ) async {
    final progress = ValueNotifier<double?>(null);
    final navigator = Navigator.of(context, rootNavigator: true);

    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return PopScope(
          canPop: false,
          child: AlertDialog(
            title: const Text('Mengunduh pembaruan'),
            content: ValueListenableBuilder<double?>(
              valueListenable: progress,
              builder: (_, value, __) {
                final percent = value == null
                    ? null
                    : (value * 100).clamp(0, 100).round();
                return Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(99),
                      child: LinearProgressIndicator(value: value),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      percent == null
                          ? 'Menyiapkan unduhan...'
                          : 'Mengunduh... $percent%',
                      style: const TextStyle(fontSize: 13),
                    ),
                  ],
                );
              },
            ),
          ),
        );
      },
    );

    try {
      final dir = await getTemporaryDirectory();
      final safeVersion = info.version.replaceAll(
        RegExp(r'[^0-9A-Za-z._-]'),
        '_',
      );
      final savePath = '${dir.path}/djemari-update-$safeVersion.apk';

      final dio = Dio(
        BaseOptions(
          connectTimeout: const Duration(seconds: 20),
          receiveTimeout: const Duration(minutes: 10),
          headers: const {'Accept': 'application/octet-stream'},
        ),
      );

      await dio.download(
        info.apkUrl,
        savePath,
        deleteOnError: true,
        onReceiveProgress: (received, total) {
          if (total > 0) progress.value = received / total;
        },
      );

      if (navigator.canPop()) navigator.pop();

      final result = await OpenFilex.open(savePath);
      if (result.type != ResultType.done && context.mounted) {
        _showSnack(
          context,
          'APK tersimpan di $savePath. Buka manual untuk memasang.',
          fallbackUrl: info.apkUrl,
        );
      }
    } catch (error) {
      if (navigator.canPop()) navigator.pop();
      if (context.mounted) {
        _showSnack(
          context,
          'Gagal mengunduh pembaruan. Coba buka tautan rilis.',
          fallbackUrl: info.apkUrl,
        );
      }
      debugPrint('⚠️ Gagal mengunduh APK: $error');
    } finally {
      progress.dispose();
    }
  }

  void _showSnack(BuildContext context, String message, {String? fallbackUrl}) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          behavior: SnackBarBehavior.floating,
          action: fallbackUrl == null
              ? null
              : SnackBarAction(
                  label: 'Buka',
                  textColor: AppColors.accent,
                  onPressed: () => launchUrl(
                    Uri.parse(fallbackUrl),
                    mode: LaunchMode.externalApplication,
                  ),
                ),
        ),
      );
  }
}

/// Nama lama agar pemanggilan dari halaman lain tetap sederhana.
Future<void> checkUpdateFromGithub(
  BuildContext context, {
  bool force = false,
  bool silent = false,
}) {
  return AppUpdateService.instance.check(context, force: force, silent: silent);
}
