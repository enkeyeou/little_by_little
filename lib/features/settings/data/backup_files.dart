import 'dart:convert';

import 'package:file_picker/file_picker.dart';

/// Saves backups to, and reads them from, files the person chooses with the
/// system's own file screen. No storage permission is needed.
class BackupFiles {
  const BackupFiles();

  /// Returns false if the person cancelled.
  Future<bool> save(String fileName, String contents) async {
    final saved = await FilePicker.saveFile(
      fileName: fileName,
      bytes: utf8.encode(contents),
      mimeType: 'application/json',
    );
    return saved != null;
  }

  /// The chosen file's text, or null if the person cancelled. Throws a
  /// [FormatException] for a file that isn't text.
  Future<String?> open() async {
    // Any type: some file apps grey out .json files when asked to filter.
    final file = await FilePicker.pickFile();
    if (file == null) return null;

    return utf8.decode(await file.readAsBytes());
  }
}
