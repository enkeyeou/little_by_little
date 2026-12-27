import 'package:material_ui/material_ui.dart';

import '../../features/daily_tasks/data/datasources/tag_local_data_source.dart';
import '../../features/daily_tasks/domain/models/tag.dart';
import 'data_controller.dart';

class TagsController extends DataController {
  final TagLocalDataSource _source;

  final List<Tag> tags = [];

  TagsController(this._source);

  Future<void> load() async {
    try {
      final saved = await _source.getAllTags();
      tags
        ..clear()
        ..addAll(saved);
      failed = false;
      notifyListeners();
    } catch (error, stackTrace) {
      markFailed('tags', error, stackTrace);
    }
  }

  Future<Tag> create(String name, Color color) async {
    final now = DateTime.now();
    final tag = Tag(
      id: now.microsecondsSinceEpoch.toString(),
      name: name,
      color: color,
      createdAt: now,
    );

    await _source.insertTag(tag);
    tags.add(tag);
    notifyListeners();
    return tag;
  }
}
