import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

const String kUpdateManifestUrl =
    'https://raw.githubusercontent.com/Ayachui/incatrail/main/ledger-app/releases/version.json';

class AppVersionInfo {
  const AppVersionInfo({
    required this.versionCode,
    required this.versionName,
  });

  final int versionCode;
  final String versionName;

  static const AppVersionInfo fallback = AppVersionInfo(
    versionCode: 3,
    versionName: '1.2.0',
  );
}

class RemoteUpdateInfo {
  const RemoteUpdateInfo({
    required this.versionCode,
    required this.versionName,
    required this.apkUrl,
    required this.changelog,
  });

  final int versionCode;
  final String versionName;
  final String apkUrl;
  final String changelog;

  factory RemoteUpdateInfo.fromJson(Map<String, dynamic> json) {
    final code = json['versionCode'];
    final name = json['versionName'];
    final url = json['apkUrl'];
    final log = json['changelog'];

    if (code is! int || name is! String || url is! String || url.trim().isEmpty) {
      throw const FormatException('Неверный формат manifest обновления (version.json)');
    }

    return RemoteUpdateInfo(
      versionCode: code,
      versionName: name.trim(),
      apkUrl: url.trim(),
      changelog: log is String ? log.trim() : '',
    );
  }
}

bool isUpdateAvailable(RemoteUpdateInfo remote, AppVersionInfo local) {
  return remote.versionCode > local.versionCode;
}

class UpdateService {
  UpdateService({MethodChannel? channel})
      : _channel = channel ?? const MethodChannel('com.incatrail.ledger/updater');

  final MethodChannel _channel;

  Future<AppVersionInfo> getCurrentVersion() async {
    try {
      final raw = await _channel.invokeMapMethod<String, dynamic>('getVersionInfo');
      if (raw == null) return AppVersionInfo.fallback;
      final code = raw['versionCode'] as int?;
      final name = raw['versionName'] as String?;
      if (code == null || name == null || name.isEmpty) {
        return AppVersionInfo.fallback;
      }
      return AppVersionInfo(versionCode: code, versionName: name);
    } catch (_) {
      return AppVersionInfo.fallback;
    }
  }

  Future<RemoteUpdateInfo?> checkForUpdate({AppVersionInfo? currentVersion}) async {
    final local = currentVersion ?? await getCurrentVersion();
    final uri = Uri.parse(
      '$kUpdateManifestUrl?t=${DateTime.now().millisecondsSinceEpoch}',
    );
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 8);
    try {
      final request = await client.getUrl(uri).timeout(const Duration(seconds: 8));
      request.headers.set(HttpHeaders.cacheControlHeader, 'no-cache');
      final response = await request.close().timeout(const Duration(seconds: 8));
      if (response.statusCode != HttpStatus.ok) {
        throw HttpException('HTTP ${response.statusCode} при проверке обновлений', uri: uri);
      }
      final body = await response.transform(utf8.decoder).join().timeout(const Duration(seconds: 8));
      final decoded = jsonDecode(body);
      if (decoded is! Map<String, dynamic>) {
        throw const FormatException('Ожидался JSON-объект в version.json');
      }
      final remote = RemoteUpdateInfo.fromJson(decoded);
      return isUpdateAvailable(remote, local) ? remote : null;
    } finally {
      client.close(force: true);
    }
  }

  Future<String> downloadApk(
    String apkUrl, {
    required void Function(int received, int total) onProgress,
  }) async {
    final cacheDir = await getTemporaryDirectory();
    final updatesDir = Directory(p.join(cacheDir.path, 'updates'));
    if (!await updatesDir.exists()) {
      await updatesDir.create(recursive: true);
    }
    final targetFile = File(p.join(updatesDir.path, 'Ledger-update.apk'));
    if (await targetFile.exists()) {
      await targetFile.delete();
    }

    final client = HttpClient()..connectionTimeout = const Duration(seconds: 15);
    try {
      final request = await client.getUrl(Uri.parse(apkUrl));
      request.followRedirects = true;
      request.maxRedirects = 8;
      final response = await request.close();
      if (response.statusCode != HttpStatus.ok) {
        throw HttpException('Ошибка загрузки APK: HTTP ${response.statusCode}');
      }

      final total = response.contentLength;
      var received = 0;
      final sink = targetFile.openWrite();
      try {
        await for (final chunk in response) {
          sink.add(chunk);
          received += chunk.length;
          onProgress(received, total);
        }
      } finally {
        await sink.flush();
        await sink.close();
      }

      // Verify non-empty ZIP/APK magic header ("PK")
      final raf = await targetFile.open();
      try {
        final len = await raf.length();
        if (len < 1024) {
          throw const FormatException('Загруженный файл повреждён или слишком мал');
        }
        final header = await raf.read(2);
        if (header.length < 2 || header[0] != 0x50 || header[1] != 0x4B) {
          throw const FormatException('Загруженный файл не является APK');
        }
      } finally {
        await raf.close();
      }

      return targetFile.path;
    } catch (e) {
      if (await targetFile.exists()) {
        await targetFile.delete();
      }
      rethrow;
    } finally {
      client.close(force: true);
    }
  }

  /// Launches Android's package installer for [filePath].
  /// Returns `"started"` or `"needs_permission"` (when unknown-sources settings were opened).
  Future<String> installApk(String filePath) async {
    final result = await _channel.invokeMethod<String>(
      'installApk',
      {'path': filePath},
    );
    return result ?? 'started';
  }
}
