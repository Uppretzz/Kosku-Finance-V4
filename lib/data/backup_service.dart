import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../core/app_settings.dart';
import 'finance_database.dart';

class BackupService {
  BackupService._();
  static final BackupService instance = BackupService._();

  Timer? _debounce;
  bool _writing = false;
  String? lastExternalBackupError;

  static const MethodChannel _storageChannel = MethodChannel(
    'com.kosku.finance/storage',
  );

  DateTime? lastBackupAt;

  Future<Map<String, dynamic>> _buildPayload() async {
    final data = <String, dynamic>{
      'database': await FinanceDatabase.instance.exportSnapshot(),
      'settings': AppSettings.instance.toJson(),
    };

    final canonical = jsonEncode(data);

    return {
      'manifest': {
        'appId': 'com.kosku.finance',
        'appName': 'KosKu Finance',
        'schemaVersion': 2,
        'createdAt': DateTime.now().toUtc().toIso8601String(),
      },
      'data': data,
      'checksumSha256': sha256.convert(utf8.encode(canonical)).toString(),
    };
  }

  Future<Directory> _backupDirectory() async {
    final root = await getApplicationDocumentsDirectory();
    final directory = Directory('${root.path}/kosku_backups');

    if (!await directory.exists()) {
      await directory.create(recursive: true);
    }

    return directory;
  }

  void scheduleAutomaticBackup() {
    _debounce?.cancel();

    _debounce = Timer(const Duration(seconds: 3), () async {
      try {
        await createAutomaticBackup();
      } catch (error) {
        debugPrint('KosKu automatic backup failed: $error');
      }
    });
  }

  Future<File> createAutomaticBackup() async {
    if (_writing) {
      await Future<void>.delayed(const Duration(milliseconds: 500));
      return createAutomaticBackup();
    }

    _writing = true;

    try {
      final directory = await _backupDirectory();
      final payload = await _buildPayload();

      final stamp = DateTime.now().toIso8601String().replaceAll(':', '-');

      final file = File('${directory.path}/kosku_auto_$stamp.json');

      await file.writeAsString(jsonEncode(payload), flush: true);

      lastBackupAt = DateTime.now();

      await _copyToSelectedFolder(file);

      final files =
          directory
              .listSync()
              .whereType<File>()
              .where((f) => f.path.endsWith('.json'))
              .toList()
            ..sort(
              (a, b) => b.lastModifiedSync().compareTo(a.lastModifiedSync()),
            );

      for (final old in files.skip(10)) {
        await old.delete();
      }

      return file;
    } finally {
      _writing = false;
    }
  }

  Future<void> _copyToSelectedFolder(File source) async {
    final uri = AppSettings.instance.backupTreeUri;

    if (uri == null || uri.isEmpty) return;

    try {
      await _storageChannel.invokeMethod<bool>('writeBackupFile', {
        'treeUri': uri,
        'fileName': source.uri.pathSegments.last,
        'bytes': await source.readAsBytes(),
      });

      lastExternalBackupError = null;
    } catch (error) {
      lastExternalBackupError = error.toString();

      debugPrint('KosKu external SAF backup failed: $error');
    }
  }

  Future<String?> selectBackupFolder() async {
    try {
      final uri = await _storageChannel.invokeMethod<String>(
        'pickBackupFolder',
      );

      if (uri != null && uri.isNotEmpty) {
        await AppSettings.instance.setBackupTreeUri(uri);
      }

      return uri;
    } on PlatformException catch (error) {
      throw StateError(error.message ?? 'Tidak dapat memilih folder backup.');
    }
  }

  Future<void> ensureDailyBackup() async {
    final latest = await latestLocalBackup();

    if (latest == null ||
        DateTime.now().difference(latest) >= const Duration(hours: 24)) {
      await createAutomaticBackup();
    }
  }

  Future<File> createManualBackup() async {
    final payload = await _buildPayload();
    final temp = await getTemporaryDirectory();

    final file = File(
      '${temp.path}/KosKu-Finance-Backup-${DateTime.now().millisecondsSinceEpoch}.json',
    );

    await file.writeAsString(jsonEncode(payload), flush: true);

    return file;
  }

  Future<void> shareManualBackup() async {
    final file = await createManualBackup();

    await SharePlus.instance.share(
      ShareParams(
        files: [XFile(file.path, mimeType: 'application/json')],
        text: 'Backup data KosKu Finance. Simpan berkas ini di lokasi aman.',
        subject: 'Backup KosKu Finance',
      ),
    );
  }

  // FIX: Menggunakan API file_picker versi 12 ke atas.
  // Tidak lagi menggunakan FilePicker.platform.pickFiles().
  Future<String> restoreFromPicker() async {
    final picked = await FilePicker.pickFile(
      type: FileType.custom,
      allowedExtensions: ['json'],
    );

    if (picked == null) {
      return 'Pemulihan dibatalkan.';
    }

    final bytes = await picked.readAsBytes();

    final decoded = jsonDecode(utf8.decode(bytes));

    if (decoded is! Map<String, dynamic>) {
      throw FormatException('Format backup tidak valid.');
    }

    await restorePayload(decoded);

    return 'Backup berhasil dipulihkan.';
  }

  Future<void> restorePayload(Map<String, dynamic> payload) async {
    final manifest = payload['manifest'];
    final data = payload['data'];
    final checksum = payload['checksumSha256']?.toString();

    if (manifest is! Map || data is! Map || checksum == null) {
      throw FormatException('Berkas ini bukan backup KosKu Finance.');
    }

    if (manifest['appId'] != 'com.kosku.finance' ||
        ![1, 2].contains(manifest['schemaVersion'])) {
      throw FormatException(
        'Backup berasal dari aplikasi atau versi skema yang tidak cocok.',
      );
    }

    final actual = sha256.convert(utf8.encode(jsonEncode(data))).toString();

    if (actual != checksum) {
      throw FormatException(
        'Checksum tidak cocok. Berkas mungkin rusak atau berubah.',
      );
    }

    // Safety copy before replacing the user's current database.
    await createAutomaticBackup();

    final databaseData = data['database'];

    if (databaseData is! Map<String, dynamic>) {
      throw FormatException('Data database backup tidak lengkap.');
    }

    await FinanceDatabase.instance.restoreSnapshot(databaseData);

    final settings = data['settings'];

    if (settings is Map<String, dynamic>) {
      await AppSettings.instance.restoreFromJson(settings);
    }
  }

  Future<int> localBackupCount() async {
    final dir = await _backupDirectory();

    return dir
        .listSync()
        .whereType<File>()
        .where((f) => f.path.endsWith('.json'))
        .length;
  }

  Future<DateTime?> latestLocalBackup() async {
    final dir = await _backupDirectory();

    final files = dir
        .listSync()
        .whereType<File>()
        .where((f) => f.path.endsWith('.json'))
        .toList();

    if (files.isEmpty) return null;

    files.sort((a, b) => b.lastModifiedSync().compareTo(a.lastModifiedSync()));

    return files.first.lastModified();
  }
}
