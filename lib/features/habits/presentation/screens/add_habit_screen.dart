import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/app_colors.dart';
import '../../domain/models/habit.dart';
import '../widgets/habit_appearance_fields.dart';
import '../widgets/habit_form_style.dart';
import '../widgets/habit_reminder_field.dart';
import '../widgets/habit_schedule_fields.dart';
import '../../domain/models/habit_icon.dart';

class AddHabitScreen extends StatefulWidget {
  final Habit? habit;

  const AddHabitScreen({super.key, this.habit});

  bool get isEditing => habit != null;

  @override
  State<AddHabitScreen> createState() => _AddHabitScreenState();
}

class _AddHabitScreenState extends State<AddHabitScreen> {
  late final TextEditingController _nameController;
  late final TextEditingController _descriptionController;

  late String _selectedIconKey;
  late Color _selectedColor;
  late String _trackingType;
  late final TextEditingController _counterGoalController;
  late final TextEditingController _counterUnitController;
  late String _counterGoalPeriod;
  late String _scheduleType;

  late final Set<int> _selectedWeekdays;

  late int _everyNDays;
  late int _weeklyTarget;
  int? _reminderMinutes;

  bool _showNameError = false;
  bool _showCounterGoalError = false;
  bool _showScheduleError = false;
  bool _showCounterUnitError = false;

  // Used to scroll to the first invalid field, which the pinned button
  // would otherwise leave off screen.
  final _nameKey = GlobalKey();
  final _counterKey = GlobalKey();
  final _scheduleKey = GlobalKey();

  @override
  void initState() {
    super.initState();

    final habit = widget.habit;

    _nameController = TextEditingController(text: habit?.name ?? '');

    _descriptionController = TextEditingController(
      text: habit?.description ?? '',
    );

    _selectedIconKey = habit?.iconKey ?? 'sprout';
    _selectedColor = habit?.color ?? AppColors.primary;

    _trackingType = habit?.trackingType == TrackingType.counter
        ? 'Counter'
        : 'Completion';

    _counterGoalController = TextEditingController(
      text: habit?.counterGoal?.toString() ?? '',
    );
    _counterUnitController = TextEditingController(
      text: habit?.counterUnit ?? 'times',
    );

    _counterGoalPeriod = habit?.counterGoalPeriod == CounterGoalPeriod.weekly
        ? 'Weekly'
        : 'Daily';

    _scheduleType = switch (habit?.scheduleType) {
      HabitScheduleType.selectedDays => 'Selected days',
      HabitScheduleType.everyNDays => 'Every N days',
      HabitScheduleType.weeklyTarget => 'Weekly target',
      _ => 'Every day',
    };

    _selectedWeekdays = Set<int>.from(habit?.selectedWeekdays ?? {});
    _everyNDays = habit?.everyNDays ?? 2;
    _weeklyTarget = habit?.weeklyTarget ?? 3;
    _reminderMinutes = habit != null && habit.hasReminder
        ? habit.reminderMinutes
        : null;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    _counterGoalController.dispose();
    _counterUnitController.dispose();
    super.dispose();
  }

  void _save() {
    final counterGoal = _counterGoalController.text.trim();
    final counterUnit = _counterUnitController.text.trim();
    final scheduleIsInvalid =
        _scheduleType == 'Selected days' && _selectedWeekdays.isEmpty;
    final nameIsEmpty = _nameController.text.trim().isEmpty;

    final goal = int.tryParse(counterGoal);

    final counterGoalIsInvalid =
        _trackingType == 'Counter' &&
        counterGoal.isNotEmpty &&
        (goal == null || goal <= 0);

    final counterUnitIsInvalid =
        _trackingType == 'Counter' &&
        counterGoal.isNotEmpty &&
        counterUnit.isEmpty;

    setState(() {
      _showNameError = nameIsEmpty;
      _showCounterGoalError = counterGoalIsInvalid;
      _showScheduleError = scheduleIsInvalid;
      _showCounterUnitError = counterUnitIsInvalid;
    });

    if (nameIsEmpty ||
        counterGoalIsInvalid ||
        scheduleIsInvalid ||
        counterUnitIsInvalid) {
      _revealFirstError(
        nameIsEmpty
            ? _nameKey
            : counterGoalIsInvalid || counterUnitIsInvalid
            ? _counterKey
            : _scheduleKey,
      );
      return;
    }

    final existingHabit = widget.habit;

    final habit = Habit(
      id: existingHabit?.id ?? DateTime.now().microsecondsSinceEpoch.toString(),
      name: _nameController.text.trim(),
      description: _descriptionController.text.trim(),
      emoji: existingHabit?.emoji ?? '🌱',
      iconKey: _selectedIconKey,
      color: _selectedColor,
      trackingType: _trackingType == 'Counter'
          ? TrackingType.counter
          : TrackingType.completion,
      counterGoal: _trackingType == 'Counter' && counterGoal.isNotEmpty
          ? int.tryParse(counterGoal)
          : null,
      counterUnit: counterUnit.isEmpty ? 'times' : counterUnit,
      counterGoalPeriod: _counterGoalPeriod == 'Weekly'
          ? CounterGoalPeriod.weekly
          : CounterGoalPeriod.daily,
      scheduleType: _scheduleType == 'Selected days'
          ? HabitScheduleType.selectedDays
          : _scheduleType == 'Every N days'
          ? HabitScheduleType.everyNDays
          : _scheduleType == 'Weekly target'
          ? HabitScheduleType.weeklyTarget
          : HabitScheduleType.everyDay,
      selectedWeekdays: Set<int>.unmodifiable(_selectedWeekdays),
      everyNDays: _everyNDays,
      weeklyTarget: _weeklyTarget,
      createdAt: existingHabit?.createdAt ?? DateTime.now(),
      sortOrder: existingHabit?.sortOrder,
      // -1 records that a reminder was turned off.
      reminderMinutes:
          _reminderMinutes ??
          (existingHabit?.reminderMinutes == null ? null : -1),
    );

    Navigator.pop(
      context,
      existingHabit == null
          ? habit
          : habit.keepingHistoryOf(existingHabit, today: DateTime.now()),
    );
  }

  void _revealFirstError(GlobalKey key) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final target = key.currentContext;
      if (target == null || !target.mounted) return;

      Scrollable.ensureVisible(
        target,
        alignment: 0.1,
        duration: const Duration(milliseconds: 250),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(widget.isEditing ? 'Edit habit' : 'New habit'),
      ),
      body: SafeArea(
        // Not a lazy list: every field stays built, so validation can scroll
        // to any of them.
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'What habit do you want to build?',
                style: TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 24),
              ..._buildDetailsFields(),
              const SizedBox(height: 24),
              ..._buildTrackingFields(),
              const SizedBox(height: 32),
              FilledButton(
                onPressed: _save,
                child: Text(widget.isEditing ? 'Save changes' : 'Create habit'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _buildDetailsFields() {
    return [
      const HabitFieldLabel('Habit name'),
      Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildIconPreview(),
          const SizedBox(width: 12),
          Expanded(
            child: TextField(
              key: _nameKey,
              controller: _nameController,
              textCapitalization: TextCapitalization.sentences,
              style: const TextStyle(color: AppColors.textPrimary),
              onChanged: (value) {
                if (_showNameError && value.trim().isNotEmpty) {
                  setState(() {
                    _showNameError = false;
                  });
                }
              },
              decoration: habitInputDecoration(
                hintText: 'e.g. Read for 15 minutes',
                errorText: _showNameError ? 'Please enter a habit name.' : null,
              ),
            ),
          ),
        ],
      ),
      const SizedBox(height: 24),
      const HabitFieldLabel('Why it matters (optional)'),
      TextField(
        controller: _descriptionController,
        minLines: 3,
        maxLines: 3,
        textAlignVertical: TextAlignVertical.top,
        textCapitalization: TextCapitalization.sentences,
        style: const TextStyle(color: AppColors.textPrimary),
        decoration: habitInputDecoration(
          hintText: 'e.g. Wind down before sleep',
        ),
      ),
      const SizedBox(height: 24),
      const HabitFieldLabel('Icon'),
      HabitIconPicker(
        selectedKey: _selectedIconKey,
        selectedColor: _selectedColor,
        onSelected: (key) => setState(() => _selectedIconKey = key),
      ),
      const SizedBox(height: 24),
      const HabitFieldLabel('Color'),
      HabitColorPicker(
        selectedColor: _selectedColor,
        onSelected: (color) => setState(() => _selectedColor = color),
      ),
    ];
  }

  /// The icon as it will appear in the habit list on the home screen.
  Widget _buildIconPreview() {
    return Container(
      width: 56,
      height: 56,
      decoration: BoxDecoration(
        color: _selectedColor.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Icon(
        HabitIconCatalog.getByKey(_selectedIconKey).icon,
        key: const ValueKey('habit-preview-icon'),
        color: _selectedColor,
      ),
    );
  }

  List<Widget> _buildTrackingFields() {
    return [
      const HabitFieldLabel('Tracking method'),
      HabitSegmentedButton(
        options: const ['Completion', 'Counter'],
        selected: _trackingType,
        onSelected: (type) => setState(() => _trackingType = type),
      ),
      // Marks where the counter fields start, for scrolling to their errors.
      SizedBox(key: _counterKey),
      if (_trackingType == 'Counter') ..._buildCounterFields(),
      const SizedBox(height: 24),
      HabitScheduleFields(
        key: _scheduleKey,
        scheduleType: _scheduleType,
        selectedWeekdays: _selectedWeekdays,
        everyNDays: _everyNDays,
        weeklyTarget: _weeklyTarget,
        showScheduleError: _showScheduleError,
        onScheduleTypeChanged: (schedule) {
          setState(() => _scheduleType = schedule);
        },
        onWeekdayToggled: (weekday) {
          setState(() {
            if (_selectedWeekdays.contains(weekday)) {
              _selectedWeekdays.remove(weekday);
            } else {
              _selectedWeekdays.add(weekday);
            }
            if (_selectedWeekdays.isNotEmpty) {
              _showScheduleError = false;
            }
          });
        },
        onEveryNDaysChanged: (value) {
          setState(() => _everyNDays = value);
        },
        onWeeklyTargetChanged: (value) {
          setState(() => _weeklyTarget = value);
        },
      ),
      const SizedBox(height: 24),
      const HabitFieldLabel('Reminder'),
      HabitReminderField(
        minutes: _reminderMinutes,
        onChanged: (minutes) => setState(() => _reminderMinutes = minutes),
      ),
    ];
  }

  List<Widget> _buildCounterFields() {
    return [
      const SizedBox(height: 24),
      const HabitFieldLabel('Target amount (optional)'),
      TextField(
        key: const ValueKey('habit-counter-goal'),
        controller: _counterGoalController,
        keyboardType: TextInputType.number,
        onChanged: (value) {
          final goal = int.tryParse(value);

          if (_showCounterGoalError &&
              (value.trim().isEmpty || (goal != null && goal > 0))) {
            setState(() {
              _showCounterGoalError = false;
            });
          }
        },
        style: const TextStyle(color: AppColors.textPrimary),
        decoration: habitInputDecoration(
          hintText: 'e.g. 8',
          errorText: _showCounterGoalError
              ? 'Enter a valid amount greater than zero.'
              : null,
        ),
      ),
      const SizedBox(height: 24),
      const HabitFieldLabel('Unit'),
      TextField(
        key: const ValueKey('habit-counter-unit'),
        controller: _counterUnitController,
        onChanged: (value) {
          if (_showCounterUnitError && value.trim().isNotEmpty) {
            setState(() {
              _showCounterUnitError = false;
            });
          }
        },
        style: const TextStyle(color: AppColors.textPrimary),
        decoration: habitInputDecoration(
          hintText: 'e.g. glasses, pages, minutes',
          errorText: _showCounterUnitError ? 'Please enter a unit.' : null,
        ),
      ),
      const SizedBox(height: 24),
      const HabitFieldLabel('Goal frequency'),
      HabitSegmentedButton(
        options: const ['Daily', 'Weekly'],
        selected: _counterGoalPeriod,
        onSelected: (period) => setState(() => _counterGoalPeriod = period),
      ),
    ];
  }
}
