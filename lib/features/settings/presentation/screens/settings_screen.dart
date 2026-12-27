import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../core/utils/day_labels.dart';
import '../../data/backup_files.dart';
import '../../data/backup_service.dart';
import '../../domain/backup_codec.dart';

class SettingsScreen extends StatefulWidget {
  /// Called after a restore so the rest of the app can reload its data.
  final Future<void> Function()? onDataRestored;

  /// Swap in a fake for tests; defaults to the real database-backed service.
  final BackupService? backupService;

  /// Swap in a fake for tests; defaults to the system file screen.
  final BackupFiles backupFiles;

  /// Opens tag management. When null, the Tags card is hidden.
  final VoidCallback? onManageTags;

  /// Opens the archived habits.
  final VoidCallback? onShowArchived;

  const SettingsScreen({
    super.key,
    this.onDataRestored,
    this.backupService,
    this.backupFiles = const BackupFiles(),
    this.onManageTags,
    this.onShowArchived,
  });

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late final BackupService _service = widget.backupService ?? BackupService();
  bool _busy = false;

  static String _plural(int count, String singular, String plural) =>
      '$count ${count == 1 ? singular : plural}';

  static String _describe(BackupData data) {
    final parts = [
      _plural(data.habits.length, 'habit', 'habits'),
      _plural(data.progress.length, 'daily log', 'daily logs'),
      _plural(data.tasks.length, 'task', 'tasks'),
      if (data.tags.isNotEmpty) _plural(data.tags.length, 'tag', 'tags'),
    ];
    return '${parts.sublist(0, parts.length - 1).join(', ')} and ${parts.last}';
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _copyBackup() async {
    setState(() => _busy = true);
    try {
      final data = await _service.collect();
      await Clipboard.setData(ClipboardData(text: BackupCodec.encode(data)));
      _showMessage(
        'Backup copied: ${_describe(data)}. '
        'Paste it somewhere safe, like a note or an email to yourself.',
      );
    } catch (error) {
      _showMessage('Could not create a backup: $error');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _saveBackupFile() async {
    setState(() => _busy = true);
    try {
      final data = await _service.collect();
      final saved = await widget.backupFiles.save(
        'little_by_little_backup_${dateKey(DateTime.now())}.json',
        BackupCodec.encode(data),
      );
      if (saved) _showMessage('Backup saved: ${_describe(data)}.');
    } catch (error) {
      _showMessage('Could not save the backup: $error');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _restoreFromClipboard() {
    return _restoreBackup(() async {
      final clipboard = await Clipboard.getData(Clipboard.kTextPlain);
      final text = clipboard?.text;
      if (text == null || text.trim().isEmpty) {
        _showMessage('Your clipboard is empty. Copy a backup first.');
        return null;
      }
      return text;
    });
  }

  Future<void> _restoreFromFile() {
    return _restoreBackup(() async {
      try {
        return await widget.backupFiles.open();
      } on FormatException {
        _showMessage("That file isn't a Little by Little backup.");
        return null;
      }
    });
  }

  /// Restores the backup returned by [read], after checking and confirming it.
  /// [read] returns null when there is nothing to restore.
  Future<void> _restoreBackup(Future<String?> Function() read) async {
    setState(() => _busy = true);
    try {
      final text = await read();
      if (text == null) return;

      final BackupData data;
      try {
        data = BackupCodec.decode(text);
      } on BackupFormatException catch (error) {
        _showMessage(error.message);
        return;
      }

      if (!mounted) return;
      final confirmed = await _confirmRestore(data);
      if (confirmed != true) return;

      await _service.restore(data);
      await widget.onDataRestored?.call();
      _showMessage('Restored ${_describe(data)}.');
    } catch (error) {
      _showMessage('Could not restore the backup: $error');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<bool?> _confirmRestore(BackupData data) {
    return showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Restore this backup?'),
        content: Text(
          'Found ${_describe(data)}.\n\n'
          'They will be added to what is on this device. Anything with the '
          'same identity is overwritten by the backup, and nothing is deleted.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Restore'),
          ),
        ],
      ),
    );
  }

  Widget _card({required List<Widget> children}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: children,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Settings', style: Theme.of(context).textTheme.headlineMedium),
            const SizedBox(height: 6),
            Text(
              'Your data stays on this device.',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            const SizedBox(height: 24),
            if (widget.onManageTags != null) ...[
              _card(
                children: [
                  const Text(
                    'Tags',
                    style: TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Create, rename and recolor the tags you use to organise '
                    'your daily tasks.',
                    style: TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 13,
                      height: 1.5,
                    ),
                  ),
                  const SizedBox(height: 18),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: widget.onManageTags,
                      icon: const Icon(Icons.sell_outlined, size: 18),
                      label: const Text('Manage tags'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.primary,
                        side: const BorderSide(color: AppColors.border),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
            ],
            if (widget.onShowArchived != null) ...[
              _card(
                children: [
                  const Text(
                    'Archived habits',
                    style: TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'See habits you have put away, and bring them back.',
                    style: TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 13,
                      height: 1.5,
                    ),
                  ),
                  const SizedBox(height: 18),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: widget.onShowArchived,
                      icon: const Icon(Icons.inventory_2_outlined, size: 18),
                      label: const Text('View archived'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.primary,
                        side: const BorderSide(color: AppColors.border),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
            ],
            _card(
              children: [
                const Text(
                  'Backup',
                  style: TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Little by Little keeps everything on your phone, so a '
                  'backup protects your habits and history if you ever '
                  'switch devices or reinstall.',
                  style: TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 13,
                    height: 1.5,
                  ),
                ),
                const SizedBox(height: 18),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: _busy ? null : _saveBackupFile,
                    icon: const Icon(Icons.save_alt_rounded, size: 18),
                    label: const Text('Save to file'),
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: AppColors.background,
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: _busy ? null : _restoreFromFile,
                    icon: const Icon(Icons.folder_open_rounded, size: 18),
                    label: const Text('Restore from file'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.primary,
                      side: const BorderSide(color: AppColors.border),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: _busy ? null : _copyBackup,
                    icon: const Icon(Icons.copy_rounded, size: 18),
                    label: const Text('Copy backup'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.primary,
                      side: const BorderSide(color: AppColors.border),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: _busy ? null : _restoreFromClipboard,
                    icon: const Icon(Icons.restore_rounded, size: 18),
                    label: const Text('Restore from clipboard'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.primary,
                      side: const BorderSide(color: AppColors.border),
                    ),
                  ),
                ),
                if (_busy) ...[
                  const SizedBox(height: 16),
                  const LinearProgressIndicator(minHeight: 3),
                ],
              ],
            ),
            const SizedBox(height: 16),
            _card(
              children: [
                const Text(
                  'About',
                  style: TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Little by Little. Small steps still count.',
                  style: TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 13,
                    height: 1.5,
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
