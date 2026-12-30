import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/dose_log.dart';
import '../models/medication.dart';
import '../models/pet.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';

class DoseCalendarScreen extends StatefulWidget {
  final String? petId;

  const DoseCalendarScreen({super.key, this.petId});

  @override
  State<DoseCalendarScreen> createState() => _DoseCalendarScreenState();
}

enum _DayDotKind { given, partialOrSkipped, missed }

class _UnloggedDueDose {
  final Medication medication;
  final Pet? pet;
  final String slot;

  const _UnloggedDueDose({
    required this.medication,
    required this.pet,
    required this.slot,
  });
}

class _DaySummary {
  final List<DoseLog> logs;
  final List<_UnloggedDueDose> unloggedDue;
  final List<_DayDotKind> dots;

  const _DaySummary({
    required this.logs,
    required this.unloggedDue,
    required this.dots,
  });
}

class _DoseCalendarScreenState extends State<DoseCalendarScreen> {
  static const _weekdayHeaders = ['Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat'];

  late DateTime _visibleMonth;
  late DateTime _selectedDate;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _selectedDate = DateTime(now.year, now.month, now.day);
    _visibleMonth = DateTime(now.year, now.month);
  }

  DateTime get _today {
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day);
  }

  bool _isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  void _shiftMonth(int delta) {
    setState(() {
      _visibleMonth = DateTime(_visibleMonth.year, _visibleMonth.month + delta);
    });
  }

  void _jumpToToday() {
    final t = _today;
    setState(() {
      _visibleMonth = DateTime(t.year, t.month);
      _selectedDate = t;
    });
  }

  _DaySummary _summarizeDay({
    required DateTime day,
    required DateTime today,
    required List<Medication> meds,
    required Map<String, List<DoseLog>> logsByDate,
    required AppState state,
  }) {
    final normalizedDay = DateTime(day.year, day.month, day.day);
    final key = DoseLog.formatDateKey(normalizedDay);
    final logs = List<DoseLog>.from(logsByDate[key] ?? const []);
    logs.sort((a, b) {
      final slotCmp = a.scheduledSlot.compareTo(b.scheduledSlot);
      if (slotCmp != 0) return slotCmp;
      return a.givenAt.compareTo(b.givenAt);
    });

    final loggedKeys = <String>{
      for (final log in logs) '${log.medicationId}|${log.scheduledSlot}',
    };

    final unloggedDue = <_UnloggedDueDose>[];
    int totalDue = 0;

    for (final med in meds) {
      if (!med.isDueOn(normalizedDay)) continue;
      final slots = med.scheduleTimes.isEmpty ? const ['08:00'] : med.scheduleTimes;
      final pet = state.petById(med.petId);
      for (final slot in slots) {
        totalDue++;
        if (!loggedKeys.contains('${med.id}|$slot')) {
          unloggedDue.add(_UnloggedDueDose(
            medication: med,
            pet: pet,
            slot: slot,
          ));
        }
      }
    }

    unloggedDue.sort((a, b) {
      final slotCmp = a.slot.compareTo(b.slot);
      if (slotCmp != 0) return slotCmp;
      return a.medication.name.compareTo(b.medication.name);
    });

    final givenCount = logs.where((l) => !l.skipped).length;
    final skippedCount = logs.where((l) => l.skipped).length;
    final isPast = normalizedDay.isBefore(today);

    final dots = <_DayDotKind>[];
    if (totalDue > 0) {
      if (unloggedDue.isEmpty && skippedCount == 0) {
        dots.add(_DayDotKind.given);
      } else {
        if (skippedCount > 0 || (givenCount > 0 && unloggedDue.isNotEmpty)) {
          dots.add(_DayDotKind.partialOrSkipped);
        }
        if (isPast && unloggedDue.isNotEmpty) {
          dots.add(_DayDotKind.missed);
        }
      }
    } else if (logs.isNotEmpty) {
      // PRN or ad-hoc logs on a day without scheduled doses.
      if (skippedCount > 0) {
        dots.add(_DayDotKind.partialOrSkipped);
      } else {
        dots.add(_DayDotKind.given);
      }
    }

    return _DaySummary(
      logs: logs,
      unloggedDue: unloggedDue,
      dots: dots,
    );
  }

  Color _dotColor(_DayDotKind kind) {
    switch (kind) {
      case _DayDotKind.given:
        return AppColors.mintSuccess;
      case _DayDotKind.partialOrSkipped:
        return AppColors.amberWarn;
      case _DayDotKind.missed:
        return AppColors.coralAlert;
    }
  }

  Future<void> _showEditLogDialog(
    BuildContext context,
    DoseLog log,
    Medication? med,
    Pet? pet,
  ) async {
    final state = context.read<AppState>();
    final noteCtrl = TextEditingController(text: log.note);
    final skipReasonCtrl = TextEditingController(text: log.skipReason);
    bool skipped = log.skipped;
    DateTime updatedGivenAt = log.givenAt;
    bool saving = false;

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) {
          final cs = Theme.of(ctx).colorScheme;
          final timeLabel = DateFormat('h:mm a').format(updatedGivenAt);

          Future<void> pickTime() async {
            final picked = await showTimePicker(
              context: ctx,
              initialTime: TimeOfDay.fromDateTime(updatedGivenAt),
            );
            if (picked == null) return;
            setLocal(() {
              updatedGivenAt = DateTime(
                updatedGivenAt.year,
                updatedGivenAt.month,
                updatedGivenAt.day,
                picked.hour,
                picked.minute,
              );
            });
          }

          Future<void> confirmDelete() async {
            final yes = await showDialog<bool>(
              context: ctx,
              builder: (confirmCtx) => AlertDialog(
                title: const Text('Delete dose log?'),
                content: Text(
                  'Remove this ${med?.name ?? 'dose'} entry (${log.scheduledSlot}) from ${log.dateKey}?',
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.of(confirmCtx).pop(false),
                    child: const Text('Cancel'),
                  ),
                  FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.coralAlert,
                      foregroundColor: Colors.white,
                    ),
                    onPressed: () => Navigator.of(confirmCtx).pop(true),
                    child: const Text('Delete'),
                  ),
                ],
              ),
            );
            if (yes == true && ctx.mounted) {
              setLocal(() => saving = true);
              await state.deleteDoseLogById(log.id);
              if (ctx.mounted) Navigator.of(ctx).pop();
            }
          }

          Future<void> save() async {
            if (saving) return;
            setLocal(() => saving = true);
            final updated = log.copyWith(
              givenAt: updatedGivenAt,
              note: noteCtrl.text.trim(),
              skipped: skipped,
              skipReason: skipped ? skipReasonCtrl.text.trim() : '',
            );
            await state.updateDoseLog(updated);
            if (ctx.mounted) Navigator.of(ctx).pop();
          }

          return AlertDialog(
            title: const Text('Edit Log'),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    [
                      if (pet != null) '${pet.species.emoji} ${pet.name}',
                      med?.name ?? 'Medication',
                    ].join(' • '),
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 15,
                      color: cs.onSurface,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Slot ${log.scheduledSlot} • ${DateFormat('MMM d, y').format(updatedGivenAt)}',
                    style: TextStyle(
                      fontSize: 12.5,
                      color: cs.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 14),
                  SizedBox(
                    width: double.infinity,
                    child: SegmentedButton<bool>(
                      segments: const [
                        ButtonSegment<bool>(
                          value: false,
                          icon: Icon(Icons.check_circle_outline_rounded, size: 18),
                          label: Text('Given'),
                        ),
                        ButtonSegment<bool>(
                          value: true,
                          icon: Icon(Icons.fast_forward_outlined, size: 18),
                          label: Text('Skipped'),
                        ),
                      ],
                      selected: {skipped},
                      onSelectionChanged: (sel) {
                        setLocal(() => skipped = sel.first);
                      },
                    ),
                  ),
                  const SizedBox(height: 14),
                  InkWell(
                    borderRadius: BorderRadius.circular(14),
                    onTap: pickTime,
                    child: InputDecorator(
                      decoration: InputDecoration(
                        labelText: skipped ? 'Logged Time' : 'Time Given',
                        prefixIcon: const Icon(Icons.schedule_rounded, size: 20),
                        suffixIcon: const Icon(Icons.edit_outlined, size: 18),
                      ),
                      child: Text(timeLabel),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: noteCtrl,
                    maxLines: 2,
                    decoration: const InputDecoration(
                      labelText: 'Note (opt.)',
                      hintText: 'e.g., Given with breakfast',
                    ),
                  ),
                  if (skipped) ...[
                    const SizedBox(height: 12),
                    TextField(
                      controller: skipReasonCtrl,
                      maxLines: 2,
                      decoration: const InputDecoration(
                        labelText: 'Skip Reason (opt.)',
                        hintText: 'e.g., Vet advised pause, pet refused',
                      ),
                    ),
                  ],
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: saving ? null : confirmDelete,
                style: TextButton.styleFrom(
                  foregroundColor: AppColors.coralAlert,
                ),
                child: const Text('Delete'),
              ),
              TextButton(
                onPressed: saving ? null : () => Navigator.of(ctx).pop(),
                child: const Text('Cancel'),
              ),
              FilledButton(
                onPressed: saving ? null : save,
                child: const Text('Save'),
              ),
            ],
          );
        },
      ),
    );

    noteCtrl.dispose();
    skipReasonCtrl.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final cs = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final today = _today;

    final filteredPet = widget.petId != null ? state.petById(widget.petId!) : null;
    final meds = widget.petId == null
        ? state.medications
        : state.medications.where((m) => m.petId == widget.petId).toList();

    final logsByDate = <String, List<DoseLog>>{};
    for (final log in state.doseLogs) {
      if (widget.petId != null && log.petId != widget.petId) continue;
      logsByDate.putIfAbsent(log.dateKey, () => []).add(log);
    }

    final firstOfMonth = DateTime(_visibleMonth.year, _visibleMonth.month, 1);
    final daysInMonth = DateTime(_visibleMonth.year, _visibleMonth.month + 1, 0).day;
    // Sunday-first index: Dart weekday is Mon=1..Sun=7 -> Sun=0, Mon=1..Sat=6.
    final leadingBlanks = firstOfMonth.weekday % 7;
    final totalCells = ((leadingBlanks + daysInMonth + 6) ~/ 7) * 7;

    final selectedSummary = _summarizeDay(
      day: _selectedDate,
      today: today,
      meds: meds,
      logsByDate: logsByDate,
      state: state,
    );
    final isSelectedPast = _selectedDate.isBefore(today);
    final isSelectedToday = _isSameDay(_selectedDate, today);
    final isOnCurrentMonth =
        _visibleMonth.year == today.year && _visibleMonth.month == today.month;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          filteredPet != null
              ? '${filteredPet.name} • Dose Calendar'
              : 'Dose Calendar',
        ),
        actions: [
          if (!isOnCurrentMonth || !isSelectedToday)
            TextButton.icon(
              onPressed: _jumpToToday,
              icon: const Icon(Icons.today_rounded, size: 18),
              label: const Text('Today'),
            ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 36),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 12, 12, 16),
              child: Column(
                children: [
                  Row(
                    children: [
                      IconButton(
                        tooltip: 'Previous month',
                        onPressed: () => _shiftMonth(-1),
                        icon: const Icon(Icons.chevron_left_rounded),
                      ),
                      Expanded(
                        child: Text(
                          DateFormat('MMMM y').format(_visibleMonth),
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w800,
                                letterSpacing: -0.2,
                              ),
                        ),
                      ),
                      IconButton(
                        tooltip: 'Next month',
                        onPressed: () => _shiftMonth(1),
                        icon: const Icon(Icons.chevron_right_rounded),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: _weekdayHeaders
                        .map(
                          (dayLabel) => Expanded(
                            child: Center(
                              child: Text(
                                dayLabel,
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: cs.onSurfaceVariant,
                                ),
                              ),
                            ),
                          ),
                        )
                        .toList(),
                  ),
                  const SizedBox(height: 6),
                  GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 7,
                      mainAxisSpacing: 4,
                      crossAxisSpacing: 2,
                      childAspectRatio: 1.0,
                    ),
                    itemCount: totalCells,
                    itemBuilder: (context, index) {
                      final dayNumber = index - leadingBlanks + 1;
                      if (dayNumber < 1 || dayNumber > daysInMonth) {
                        return const SizedBox.shrink();
                      }
                      final cellDate = DateTime(
                        _visibleMonth.year,
                        _visibleMonth.month,
                        dayNumber,
                      );
                      final isToday = _isSameDay(cellDate, today);
                      final isSelected = _isSameDay(cellDate, _selectedDate);
                      final summary = _summarizeDay(
                        day: cellDate,
                        today: today,
                        meds: meds,
                        logsByDate: logsByDate,
                        state: state,
                      );

                      return InkWell(
                        borderRadius: BorderRadius.circular(14),
                        onTap: () => setState(() => _selectedDate = cellDate),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 140),
                          decoration: BoxDecoration(
                            color: isSelected
                                ? cs.primaryContainer
                                : Colors.transparent,
                            borderRadius: BorderRadius.circular(14),
                            border: isToday
                                ? Border.all(
                                    color: cs.primary,
                                    width: isSelected ? 2.0 : 1.6,
                                  )
                                : null,
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                '$dayNumber',
                                style: TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: (isToday || isSelected)
                                      ? FontWeight.w800
                                      : FontWeight.w500,
                                  color: isSelected
                                      ? cs.onPrimaryContainer
                                      : (isToday ? cs.primary : cs.onSurface),
                                ),
                              ),
                              const SizedBox(height: 3),
                              SizedBox(
                                height: 6,
                                child: summary.dots.isEmpty
                                    ? null
                                    : Row(
                                        mainAxisAlignment: MainAxisAlignment.center,
                                        children: [
                                          for (int i = 0; i < summary.dots.length; i++) ...[
                                            if (i > 0) const SizedBox(width: 3),
                                            Container(
                                              width: 6,
                                              height: 6,
                                              decoration: BoxDecoration(
                                                shape: BoxShape.circle,
                                                color: _dotColor(summary.dots[i]),
                                              ),
                                            ),
                                          ],
                                        ],
                                      ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 12),
                  Divider(color: cs.outlineVariant.withValues(alpha: 0.4)),
                  const SizedBox(height: 10),
                  Wrap(
                    alignment: WrapAlignment.center,
                    spacing: 14,
                    runSpacing: 6,
                    children: [
                      const _LegendDot(
                        color: AppColors.mintSuccess,
                        label: 'Given',
                      ),
                      const _LegendDot(
                        color: AppColors.amberWarn,
                        label: 'Partial / Skipped',
                      ),
                      const _LegendDot(
                        color: AppColors.coralAlert,
                        label: 'Missed',
                      ),
                      _LegendOutline(
                        color: cs.primary,
                        label: 'Today',
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      DateFormat('EEEE, MMM d, y').format(_selectedDate),
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      isSelectedToday
                          ? 'Today'
                          : (isSelectedPast ? 'Past day' : 'Upcoming day'),
                      style: TextStyle(
                        fontSize: 12.5,
                        color: cs.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              if (selectedSummary.logs.isNotEmpty)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: isDark
                        ? AppColors.darkSurfaceHigh
                        : AppColors.mintSoft,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    '${selectedSummary.logs.length} logged',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: isDark
                          ? const Color(0xFF93E0BE)
                          : AppColors.mintSuccess,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          if (selectedSummary.logs.isEmpty && selectedSummary.unloggedDue.isEmpty)
            Card(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 28),
                child: Column(
                  children: [
                    Icon(
                      Icons.event_available_rounded,
                      size: 36,
                      color: cs.onSurfaceVariant.withValues(alpha: 0.6),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      'No doses scheduled or logged',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 15,
                        color: cs.onSurface,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Tap another date on the calendar to review adherence.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 13,
                        color: cs.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          if (selectedSummary.logs.isNotEmpty) ...[
            Text(
              'Logged Doses',
              style: Theme.of(context).textTheme.labelLarge?.copyWith(
                    color: cs.onSurfaceVariant,
                  ),
            ),
            const SizedBox(height: 8),
            for (final log in selectedSummary.logs) ...[
              _buildLoggedDoseCard(
                context: context,
                log: log,
                med: state.medicationById(log.medicationId),
                pet: state.petById(log.petId),
                showPet: widget.petId == null,
              ),
              const SizedBox(height: 8),
            ],
          ],
          if (selectedSummary.unloggedDue.isNotEmpty) ...[
            if (selectedSummary.logs.isNotEmpty) const SizedBox(height: 8),
            Text(
              isSelectedPast
                  ? 'Missed Due Doses'
                  : (isSelectedToday ? 'Not Yet Logged Today' : 'Scheduled Due Doses'),
              style: Theme.of(context).textTheme.labelLarge?.copyWith(
                    color: isSelectedPast
                        ? AppColors.coralAlert
                        : cs.onSurfaceVariant,
                  ),
            ),
            const SizedBox(height: 8),
            for (final item in selectedSummary.unloggedDue) ...[
              _buildUnloggedDoseCard(
                context: context,
                item: item,
                isPast: isSelectedPast,
                isToday: isSelectedToday,
                showPet: widget.petId == null,
              ),
              const SizedBox(height: 8),
            ],
          ],
        ],
      ),
    );
  }

  Widget _buildLoggedDoseCard({
    required BuildContext context,
    required DoseLog log,
    required Medication? med,
    required Pet? pet,
    required bool showPet,
  }) {
    final cs = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isSkipped = log.skipped;

    final accent = isSkipped ? AppColors.amberWarn : AppColors.mintSuccess;
    final badgeBg = isSkipped
        ? (isDark ? const Color(0xFF3A2D1A) : AppColors.amberSoft)
        : (isDark ? const Color(0xFF19352A) : AppColors.mintSoft);

    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: () => _showEditLogDialog(context, log, med, pet),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: badgeBg,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  isSkipped
                      ? Icons.fast_forward_rounded
                      : Icons.check_circle_rounded,
                  color: accent,
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            med?.name ?? 'Unknown medicine',
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 15,
                            ),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: badgeBg,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            isSkipped ? 'Skipped' : 'Given',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: accent,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      [
                        if (showPet && pet != null)
                          '${pet.species.emoji} ${pet.name}',
                        if (med != null && med.dosage.isNotEmpty) med.dosage,
                        'Slot ${log.scheduledSlot}',
                      ].join(' • '),
                      style: TextStyle(
                        fontSize: 12.5,
                        color: cs.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '${isSkipped ? 'Logged' : 'Given'} at ${DateFormat('h:mm a').format(log.givenAt)}',
                      style: TextStyle(
                        fontSize: 12,
                        color: cs.onSurfaceVariant,
                      ),
                    ),
                    if (isSkipped && log.skipReason.isNotEmpty) ...[
                      const SizedBox(height: 6),
                      Text(
                        'Reason: ${log.skipReason}',
                        style: TextStyle(
                          fontSize: 12.5,
                          color: isDark
                              ? const Color(0xFFF3BE7D)
                              : const Color(0xFF8C5314),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                    if (log.note.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        log.note,
                        style: TextStyle(
                          fontSize: 12.5,
                          color: cs.onSurface,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 6),
              Icon(
                Icons.edit_outlined,
                size: 18,
                color: cs.onSurfaceVariant,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildUnloggedDoseCard({
    required BuildContext context,
    required _UnloggedDueDose item,
    required bool isPast,
    required bool isToday,
    required bool showPet,
  }) {
    final cs = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accent = isPast ? AppColors.coralAlert : cs.primary;
    final badgeBg = isPast
        ? (isDark ? const Color(0xFF3E2222) : AppColors.coralSoft)
        : (isDark ? AppColors.darkSurfaceHigh : AppColors.sageSoft);
    final statusLabel = isPast ? 'Missed' : (isToday ? 'Due' : 'Scheduled');

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: badgeBg,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                isPast ? Icons.error_outline_rounded : Icons.schedule_rounded,
                color: accent,
                size: 22,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          item.medication.name,
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 15,
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: badgeBg,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          statusLabel,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: accent,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 3),
                  Text(
                    [
                      if (showPet && item.pet != null)
                        '${item.pet!.species.emoji} ${item.pet!.name}',
                      if (item.medication.dosage.isNotEmpty)
                        item.medication.dosage,
                      'Slot ${item.slot}',
                    ].join(' • '),
                    style: TextStyle(
                      fontSize: 12.5,
                      color: cs.onSurfaceVariant,
                    ),
                  ),
                  if (item.medication.taperNote.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Text(
                      'Taper: ${item.medication.taperNote}',
                      style: TextStyle(
                        fontSize: 12,
                        color: cs.onSurfaceVariant,
                        fontStyle: FontStyle.italic,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LegendDot extends StatelessWidget {
  final Color color;
  final String label;

  const _LegendDot({required this.color, required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: color,
          ),
        ),
        const SizedBox(width: 5),
        Text(
          label,
          style: TextStyle(
            fontSize: 11.5,
            color: Theme.of(context).colorScheme.onSurfaceVariant,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}

class _LegendOutline extends StatelessWidget {
  final Color color;
  final String label;

  const _LegendOutline({required this.color, required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(3),
            border: Border.all(color: color, width: 1.6),
          ),
        ),
        const SizedBox(width: 5),
        Text(
          label,
          style: TextStyle(
            fontSize: 11.5,
            color: Theme.of(context).colorScheme.onSurfaceVariant,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}
