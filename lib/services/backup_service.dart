import 'dart:convert';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../data/app_database.dart';

class BackupService {
  BackupService({AppDatabase? database})
    : _database = database ?? AppDatabase.instance;

  final AppDatabase _database;

  Future<File> createBackup() async {
    final data = await _database.exportData();
    final directory = await getApplicationDocumentsDirectory();
    final stamp = DateFormat('yyyyMMdd-HHmmss').format(DateTime.now());
    final file = File('${directory.path}/简账备份-$stamp.json');
    const encoder = JsonEncoder.withIndent('  ');
    await file.writeAsString(encoder.convert(data), flush: true);
    return file;
  }

  Future<File> createAndShareBackup() async {
    final file = await createBackup();
    await SharePlus.instance.share(
      ShareParams(
        subject: '简账数据备份',
        text: '这是我的简账本地数据备份，请妥善保存。',
        files: [XFile(file.path, mimeType: 'application/json')],
      ),
    );
    return file;
  }

  Future<bool> pickAndRestore() async {
    final file = await FilePicker.pickFile(
      type: FileType.custom,
      allowedExtensions: ['json'],
    );
    if (file == null) return false;
    final decoded = jsonDecode(utf8.decode(await file.readAsBytes()));
    if (decoded is! Map) throw const FormatException('不是有效的简账备份文件');
    await _database.importData(Map<String, Object?>.from(decoded));
    return true;
  }
}
