import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'update_models.dart';
import 'version.dart';

const currentAppVersion = String.fromEnvironment('APP_VERSION', defaultValue: '1.0.0');
const updateChannel = String.fromEnvironment('UPDATE_CHANNEL', defaultValue: 'stable');
const _cachedRequiredRelease = 'known_required_release';

class AppUpdateController extends ChangeNotifier {
  AppUpdateController(this.client);
  final SupabaseClient client;
  UpdateStatus status = const UpdateStatus();
  Timer? _timer;
  bool _busy = false;

  Future<void> start() async {
    if (!Platform.isWindows) return;
    await checkNow();
    _timer ??= Timer.periodic(const Duration(hours: 4), (_) => checkNow());
  }

  Future<void> checkNow() async {
    if (!Platform.isWindows || _busy) return;
    _busy = true;
    _set(const UpdateStatus(phase: UpdatePhase.checking));
    try {
      final rows = await client.from('app_releases').select().eq('platform', 'windows').eq('channel', updateChannel).eq('is_active', true).order('published_at', ascending: false).limit(1);
      if (rows.isEmpty) {
        _set(const UpdateStatus());
        return;
      }
      final release = AppRelease.fromJson(rows.first);
      if (AppVersion.parse(release.version).compareTo(AppVersion.parse(currentAppVersion)) <= 0) {
        await _clearSatisfiedRequirement();
        _set(const UpdateStatus());
        return;
      }
      final required = release.mandatory || (release.minSupportedVersion != null && AppVersion.parse(currentAppVersion).compareTo(AppVersion.parse(release.minSupportedVersion!)) < 0);
      if (required) await _cacheRequired(release);
      await _download(release, required);
    } catch (error, stack) {
      debugPrint('Falha ao verificar atualização: $error\n$stack');
      final cached = await _loadRequired();
      _set(UpdateStatus(phase: UpdatePhase.error, release: cached, required: cached != null, error: 'Não foi possível verificar ou baixar a atualização.'));
    } finally {
      _busy = false;
    }
  }

  Future<void> _download(AppRelease release, bool required) async {
    _set(UpdateStatus(phase: UpdatePhase.downloading, release: release, required: required));
    final bytes = await client.storage.from('app-updates').download(release.artifactPath);
    final calculated = sha256.convert(bytes).toString();
    if (calculated != release.sha256) throw const FormatException('SHA-256 do instalador não corresponde ao release oficial.');
    final directory = Directory('${Directory.systemTemp.path}${Platform.pathSeparator}nil_lav_updates');
    await directory.create(recursive: true);
    final safeVersion = release.version.replaceAll(RegExp(r'[^0-9A-Za-z._-]'), '_');
    final file = File('${directory.path}${Platform.pathSeparator}NIL-LAV-Setup-$safeVersion.exe');
    await file.writeAsBytes(bytes, flush: true);
    final persistedHash = sha256.convert(await file.readAsBytes()).toString();
    if (persistedHash != release.sha256) {
      await file.delete();
      throw const FormatException('O arquivo salvo falhou na verificação SHA-256.');
    }
    _set(UpdateStatus(phase: UpdatePhase.ready, release: release, required: required, installerPath: file.path));
  }

  Future<void> install() async {
    final path = status.installerPath;
    if (!Platform.isWindows || path == null || !File(path).existsSync()) return;
    _set(UpdateStatus(phase: UpdatePhase.installing, release: status.release, required: status.required, installerPath: path));
    await Process.start(path, const ['/SILENT', '/SUPPRESSMSGBOXES', '/NORESTART', '/CLOSEAPPLICATIONS'], mode: ProcessStartMode.detached);
    exit(0);
  }

  Future<void> _cacheRequired(AppRelease release) async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.setString(_cachedRequiredRelease, jsonEncode(release.toJson()));
  }

  Future<AppRelease?> _loadRequired() async {
    final preferences = await SharedPreferences.getInstance();
    final encoded = preferences.getString(_cachedRequiredRelease);
    if (encoded == null) return null;
    try {
      final release = AppRelease.fromJson(jsonDecode(encoded) as Map<String, dynamic>);
      return AppVersion.parse(currentAppVersion).compareTo(AppVersion.parse(release.version)) < 0 ? release : null;
    } catch (_) {
      return null;
    }
  }

  Future<void> _clearSatisfiedRequirement() async {
    final preferences = await SharedPreferences.getInstance();
    final cached = await _loadRequired();
    if (cached == null) await preferences.remove(_cachedRequiredRelease);
  }

  void _set(UpdateStatus value) {
    status = value;
    notifyListeners();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }
}
