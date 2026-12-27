import 'package:flutter_test/flutter_test.dart';
import 'package:little_by_little/app/theme/app_theme.dart';
import 'package:little_by_little/features/settings/data/backup_files.dart';
import 'package:little_by_little/features/settings/data/backup_service.dart';
import 'package:little_by_little/features/settings/domain/backup_codec.dart';
import 'package:little_by_little/features/settings/presentation/screens/settings_screen.dart';
import 'package:material_ui/material_ui.dart';

const _empty = BackupData(habits: [], progress: [], tasks: [], tags: []);

class _FakeService extends BackupService {
  final List<BackupData> restored = [];

  @override
  Future<BackupData> collect() async => _empty;

  @override
  Future<void> restore(BackupData data) async => restored.add(data);
}

class _FakeFiles extends BackupFiles {
  String? savedName;
  String? contents;

  @override
  Future<bool> save(String fileName, String contents) async {
    savedName = fileName;
    this.contents = contents;
    return true;
  }

  @override
  Future<String?> open() async => contents;
}

void main() {
  late _FakeService service;
  late _FakeFiles files;

  setUp(() {
    service = _FakeService();
    files = _FakeFiles();
  });

  Future<void> pumpSettings(WidgetTester tester) async {
    tester.view.physicalSize = const Size(800, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.darkTheme,
        home: Scaffold(
          body: SettingsScreen(backupService: service, backupFiles: files),
        ),
      ),
    );
  }

  Future<void> tapText(WidgetTester tester, String text) async {
    await tester.tap(find.text(text));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
  }

  testWidgets('a saved file can be restored', (tester) async {
    await pumpSettings(tester);

    await tapText(tester, 'Save to file');
    expect(files.savedName, endsWith('.json'));

    await tapText(tester, 'Restore from file');
    await tapText(tester, 'Restore');
    expect(service.restored, hasLength(1));
  });

  testWidgets('cancelling the file screen does nothing', (tester) async {
    await pumpSettings(tester);

    await tapText(tester, 'Restore from file');

    expect(find.text('Restore this backup?'), findsNothing);
    expect(find.byType(SnackBar), findsNothing);
  });

  testWidgets('a file that is not a backup is refused', (tester) async {
    files.contents = 'hello';
    await pumpSettings(tester);

    await tapText(tester, 'Restore from file');

    expect(find.text('Restore this backup?'), findsNothing);
    expect(find.byType(SnackBar), findsOneWidget);
    expect(service.restored, isEmpty);
  });
}
