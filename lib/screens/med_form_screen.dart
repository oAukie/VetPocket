import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/medication.dart';
import '../models/pet.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';

class MedFormScreen extends StatefulWidget {
  final Medication? existing;
  final String? initialPetId;

  const MedFormScreen({super.key, this.existing, this.initialPetId});

  @override
  State<MedFormScreen> createState() => _MedFormScreenState();
}

class _MedFormScreenState extends State<MedFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameCtrl;
  late final TextEditingController _dosageCtrl;
  late final TextEditingController _remainingCtrl;
  late final TextEditingController _thresholdCtrl;
  late final TextEditingController _instructionsCtrl;
  late final TextEditingController _intervalDaysCtrl;
  late final TextEditingController _taperNoteCtrl;

  String? _petId;
  late String _frequency;
  late List<String> _scheduleTimes;
  late List<int> _weekdays;
  late DateTime _startDate;
  DateTime? _endDate;
  late MedicationStatus _status;
  bool _saving = false;

  static const _frequencies = [
    'Once daily',
    'Twice daily',
    'Three times daily',
    'Every other day',
    'Weekly',
    'Monthly',
    'As needed',
  ];

  static const _weekdayLabels = [
    (1, 'Mon'),
    (2, 'Tue'),
    (3, 'Wed'),
    (4, 'Thu'),
    (5, 'Fri'),
    (6, 'Sat'),
    (7, 'Sun'),
  ];

  bool get _isEditing => widget.existing != null;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _nameCtrl = TextEditingController(text: e?.name ?? '');
    _dosageCtrl = TextEditingController(text: e?.dosage ?? '');
    _remainingCtrl = TextEditingController(
      text: e?.remainingDoses != null
          ? (e!.remainingDoses! % 1 == 0
              ? e.remainingDoses!.toInt().toString()
              : e.remainingDoses.toString())
          : '',
    );
    _thresholdCtrl = TextEditingController(
      text: e?.refillThreshold != null
          ? e!.refillThreshold!.toInt().toString()
          : '5',
    );
    _instructionsCtrl = TextEditingController(text: e?.instructions ?? '');
    _intervalDaysCtrl = TextEditingController(
      text: (e?.intervalDays ?? 0) > 0 ? e!.intervalDays.toString() : '',
    );
    _taperNoteCtrl = TextEditingController(text: e?.taperNote ?? '');

    _petId = e?.petId ?? widget.initialPetId;
    _frequency = e?.frequency ?? 'Once daily';
    _scheduleTimes = List<String>.from(e?.scheduleTimes ?? ['08:00']);
    _weekdays = List<int>.from(e?.weekdays ?? const [])..sort();
    _startDate = e?.startDate ?? DateTime.now();
    _endDate = e?.endDate;
    _status = e?.status ?? MedicationStatus.active;
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _dosageCtrl.dispose();
    _remainingCtrl.dispose();
    _thresholdCtrl.dispose();
    _instructionsCtrl.dispose();
    _intervalDaysCtrl.dispose();
    _taperNoteCtrl.dispose();
    super.dispose();
  }

  void _syncDefaultTimes(String frequency) {
    switch (frequency) {
      case 'Twice daily':
        _scheduleTimes = ['08:00', '20:00'];
      case 'Three times daily':
        _scheduleTimes = ['08:00', '14:00', '20:00'];
      case 'As needed':
        _scheduleTimes = ['PRN'];
      default:
        _scheduleTimes = ['08:00'];
    }
  }

  Future<void> _editSlotTime(int index) async {
    final parts = _scheduleTimes[index].split(':');
    final initial = TimeOfDay(
      hour: parts.length == 2 ? (int.tryParse(parts[0]) ?? 8) : 8,
      minute: parts.length == 2 ? (int.tryParse(parts[1]) ?? 0) : 0,
    );
    final picked = await showTimePicker(context: context, initialTime: initial);
    if (picked != null) {
      final formatted =
          '${picked.hour.toString().padLeft(2, '0')}:${picked.minute.toString().padLeft(2, '0')}';
      setState(() => _scheduleTimes[index] = formatted);
    }
  }

  Future<void> _pickDate({required bool isStart}) async {
    final initial = isStart ? _startDate : (_endDate ?? _startDate);
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2015),
      lastDate: DateTime.now().add(const Duration(days: 365 * 5)),
    );
    if (picked != null) {
      setState(() {
        if (isStart) {
          _startDate = picked;
        } else {
          _endDate = picked;
        }
      });
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate() || _saving) return;
    final state = context.read<AppState>();
    final chosenPetId = _petId ?? (state.pets.isNotEmpty ? state.pets.first.id : null);
    if (chosenPetId == null) return;

    setState(() => _saving = true);
    final pet = state.petById(chosenPetId);
    final parsedInterval = int.tryParse(_intervalDaysCtrl.text.trim()) ?? 0;
    final sortedWeekdays = List<int>.from(_weekdays)..sort();
    final med = Medication(
      id: widget.existing?.id ?? '',
      petId: chosenPetId,
      name: _nameCtrl.text.trim(),
      dosage: _dosageCtrl.text.trim(),
      frequency: _frequency,
      scheduleTimes: _scheduleTimes,
      weekdays: sortedWeekdays,
      intervalDays: parsedInterval < 0 ? 0 : parsedInterval,
      taperNote: _taperNoteCtrl.text.trim(),
      startDate: _startDate,
      endDate: _endDate,
      remainingDoses: double.tryParse(_remainingCtrl.text.trim()),
      refillThreshold: double.tryParse(_thresholdCtrl.text.trim()) ?? 5,
      prescribedWeightKg:
          widget.existing?.prescribedWeightKg ?? pet?.weightKg,
      instructions: _instructionsCtrl.text.trim(),
      status: _status,
      createdAt: widget.existing?.createdAt ?? DateTime.now(),
    );
    await state.saveMedication(med);
    if (mounted) Navigator.of(context).pop();
  }

  Future<void> _delete() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Delete ${widget.existing!.name}?'),
        content: const Text('Dose logs for this medicine will also be deleted.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.coralAlert),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed == true && mounted) {
      await context.read<AppState>().deleteMedication(widget.existing!.id);
      if (mounted) Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final pets = state.pets;
    _petId ??= pets.isNotEmpty ? pets.first.id : null;
    final Pet? selectedPet = _petId != null ? state.petById(_petId!) : null;
    final safetyMatches =
        state.safetyMatchesForMedication(selectedPet, _nameCtrl.text);

    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditing ? 'Edit Medicine' : 'Add Medicine'),
        actions: [
          if (_isEditing)
            IconButton(
              tooltip: 'Delete Medicine',
              icon: const Icon(Icons.delete_outline_rounded, color: AppColors.coralAlert),
              onPressed: _delete,
            ),
        ],
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 36),
          children: [
            if (pets.isNotEmpty)
              DropdownButtonFormField<String>(
                initialValue: _petId,
                decoration: const InputDecoration(
                  labelText: 'Pet *',
                  prefixIcon: Icon(Icons.pets_rounded),
                ),
                items: pets
                    .map((p) => DropdownMenuItem(
                          value: p.id,
                          child: Text('${p.species.emoji} ${p.name}'),
                        ))
                    .toList(),
                onChanged: (v) => setState(() => _petId = v),
              ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _nameCtrl,
              decoration: const InputDecoration(
                labelText: 'Medicine Name *',
                hintText: 'e.g., Apoquel, Heartgard Plus',
                prefixIcon: Icon(Icons.medication_rounded),
              ),
              textCapitalization: TextCapitalization.words,
              onChanged: (_) => setState(() {}),
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? 'Enter medicine name' : null,
            ),
            if (safetyMatches.isNotEmpty) ...[
              const SizedBox(height: 10),
              Builder(
                builder: (ctx) {
                  final isDark = Theme.of(ctx).brightness == Brightness.dark;
                  return Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: isDark ? const Color(0xFF3E1F1F) : AppColors.coralSoft,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: AppColors.coralAlert.withValues(alpha: 0.45),
                      ),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.warning_amber_rounded,
                          color: AppColors.coralAlert,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'Safety check for ${selectedPet?.name}: ${safetyMatches.join(', ')}',
                            style: TextStyle(
                              color: isDark
                                  ? const Color(0xFFF6A6A6)
                                  : const Color(0xFF9C2929),
                              fontWeight: FontWeight.w700,
                              fontSize: 13,
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ],
            const SizedBox(height: 12),
            TextFormField(
              controller: _dosageCtrl,
              decoration: const InputDecoration(
                labelText: 'Dosage *',
                hintText: 'e.g., 16 mg, 1.5 mL, 1 tablet',
              ),
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? 'Enter dosage' : null,
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              initialValue: _frequency,
              decoration: const InputDecoration(
                labelText: 'Frequency',
                prefixIcon: Icon(Icons.repeat_rounded),
              ),
              items: _frequencies
                  .map((f) => DropdownMenuItem(value: f, child: Text(f)))
                  .toList(),
              onChanged: (v) {
                if (v == null) return;
                setState(() {
                  _frequency = v;
                  _syncDefaultTimes(v);
                });
              },
            ),
            if (_frequency != 'As needed') ...[
              const SizedBox(height: 12),
              Text('Schedule Times', style: Theme.of(context).textTheme.labelLarge),
              const SizedBox(height: 6),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (int i = 0; i < _scheduleTimes.length; i++)
                    ActionChip(
                      avatar: const Icon(Icons.schedule_rounded, size: 16),
                      label: Text(_scheduleTimes[i]),
                      onPressed: () => _editSlotTime(i),
                    ),
                ],
              ),
              const SizedBox(height: 14),
              Text(
                'Custom Days of Week (opt.)',
                style: Theme.of(context).textTheme.labelLarge,
              ),
              const SizedBox(height: 2),
              Text(
                'Leave unselected to follow the frequency above.',
                style: TextStyle(
                  fontSize: 12,
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final (dayNum, label) in _weekdayLabels)
                    FilterChip(
                      label: Text(label),
                      selected: _weekdays.contains(dayNum),
                      onSelected: (selected) {
                        setState(() {
                          if (selected) {
                            if (!_weekdays.contains(dayNum)) {
                              _weekdays.add(dayNum);
                              _weekdays.sort();
                            }
                          } else {
                            _weekdays.remove(dayNum);
                          }
                        });
                      },
                    ),
                ],
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _intervalDaysCtrl,
                decoration: const InputDecoration(
                  labelText: 'Repeat every X days (opt.)',
                  hintText: '0 = off (use frequency above)',
                  prefixIcon: Icon(Icons.event_repeat_rounded),
                  suffixText: 'days',
                ),
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                validator: (v) {
                  final raw = (v ?? '').trim();
                  if (raw.isEmpty) return null;
                  final n = int.tryParse(raw);
                  if (n == null || n < 0) return 'Enter 0 or a positive number';
                  return null;
                },
              ),
            ],
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: InkWell(
                    borderRadius: BorderRadius.circular(14),
                    onTap: () => _pickDate(isStart: true),
                    child: InputDecorator(
                      decoration: const InputDecoration(
                        labelText: 'Start Date',
                        suffixIcon: Icon(Icons.calendar_today_outlined, size: 18),
                      ),
                      child: Text(DateFormat('MMM d, y').format(_startDate)),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: InkWell(
                    borderRadius: BorderRadius.circular(14),
                    onTap: () => _pickDate(isStart: false),
                    child: InputDecorator(
                      decoration: const InputDecoration(
                        labelText: 'End Date (opt.)',
                        suffixIcon: Icon(Icons.event_outlined, size: 18),
                      ),
                      child: Text(
                        _endDate == null
                            ? 'Ongoing'
                            : DateFormat('MMM d, y').format(_endDate!),
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _remainingCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Doses Remaining',
                      hintText: 'e.g., 30',
                    ),
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextFormField(
                    controller: _thresholdCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Low Alert At',
                      hintText: 'e.g., 5',
                    ),
                    keyboardType: TextInputType.number,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<MedicationStatus>(
              initialValue: _status,
              decoration: const InputDecoration(
                labelText: 'Status',
              ),
              items: MedicationStatus.values
                  .map((s) => DropdownMenuItem(value: s, child: Text(s.label)))
                  .toList(),
              onChanged: (v) {
                if (v != null) setState(() => _status = v);
              },
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _instructionsCtrl,
              maxLines: 3,
              decoration: const InputDecoration(
                labelText: 'Instructions / Notes',
                hintText: 'e.g., Give with food; refrigerate after opening',
              ),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _taperNoteCtrl,
              maxLines: 2,
              decoration: const InputDecoration(
                labelText: 'Tapering / Step-down Plan (opt.)',
                hintText: 'e.g., Week 1: 1 tab daily; Week 2: 1/2 tab every other day',
                prefixIcon: Icon(Icons.trending_down_rounded),
              ),
            ),
            const SizedBox(height: 22),
            FilledButton(
              onPressed: _saving ? null : _save,
              style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(50)),
              child: Text(_isEditing ? 'Save Changes' : 'Save Medicine'),
            ),
          ],
        ),
      ),
    );
  }
}
