import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/vet_visit.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';

class VisitFormScreen extends StatefulWidget {
  final VetVisit? existing;
  final String? initialPetId;

  const VisitFormScreen({super.key, this.existing, this.initialPetId});

  @override
  State<VisitFormScreen> createState() => _VisitFormScreenState();
}

class _VisitFormScreenState extends State<VisitFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _clinicCtrl;
  late final TextEditingController _vetCtrl;
  late final TextEditingController _reasonCtrl;
  late final TextEditingController _costCtrl;
  late final TextEditingController _notesCtrl;

  String? _petId;
  late DateTime _dateTime;
  late VetVisitStatus _status;
  bool _saving = false;

  bool get _isEditing => widget.existing != null;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _clinicCtrl = TextEditingController(text: e?.clinicName ?? '');
    _vetCtrl = TextEditingController(text: e?.vetName ?? '');
    _reasonCtrl = TextEditingController(text: e?.reason ?? '');
    _costCtrl = TextEditingController(
      text: e?.cost != null ? e!.cost!.toStringAsFixed(2) : '',
    );
    _notesCtrl = TextEditingController(text: e?.notes ?? '');
    _petId = e?.petId ?? widget.initialPetId;
    _dateTime = e?.dateTime ?? DateTime.now().add(const Duration(days: 1));
    _status = e?.status ?? VetVisitStatus.upcoming;
  }

  @override
  void dispose() {
    _clinicCtrl.dispose();
    _vetCtrl.dispose();
    _reasonCtrl.dispose();
    _costCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _dateTime,
      firstDate: DateTime(2015),
      lastDate: DateTime.now().add(const Duration(days: 365 * 5)),
    );
    if (picked != null) {
      setState(() {
        _dateTime = DateTime(
          picked.year,
          picked.month,
          picked.day,
          _dateTime.hour,
          _dateTime.minute,
        );
      });
    }
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_dateTime),
    );
    if (picked != null) {
      setState(() {
        _dateTime = DateTime(
          _dateTime.year,
          _dateTime.month,
          _dateTime.day,
          picked.hour,
          picked.minute,
        );
      });
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate() || _saving) return;
    final state = context.read<AppState>();
    final chosenPetId = _petId ?? (state.pets.isNotEmpty ? state.pets.first.id : null);
    if (chosenPetId == null) return;

    setState(() => _saving = true);
    final visit = VetVisit(
      id: widget.existing?.id ?? '',
      petId: chosenPetId,
      clinicName: _clinicCtrl.text.trim(),
      vetName: _vetCtrl.text.trim(),
      reason: _reasonCtrl.text.trim(),
      dateTime: _dateTime,
      cost: double.tryParse(_costCtrl.text.trim()),
      notes: _notesCtrl.text.trim(),
      status: _status,
      createdAt: widget.existing?.createdAt ?? DateTime.now(),
    );
    await state.saveVetVisit(visit);
    if (mounted) Navigator.of(context).pop();
  }

  Future<void> _delete() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete vet visit?'),
        content: const Text('This action cannot be undone.'),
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
      await context.read<AppState>().deleteVetVisit(widget.existing!.id);
      if (mounted) Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final pets = state.pets;
    _petId ??= pets.isNotEmpty ? pets.first.id : null;

    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditing ? 'Edit Vet Visit' : 'Add Vet Visit'),
        actions: [
          if (_isEditing)
            IconButton(
              tooltip: 'Delete Visit',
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
                onChanged: (v) {
                  setState(() {
                    _petId = v;
                    if (!_isEditing && v != null && _clinicCtrl.text.isEmpty) {
                      final p = state.petById(v);
                      if (p != null && p.vetClinicName.isNotEmpty) {
                        _clinicCtrl.text = p.vetClinicName;
                      }
                    }
                  });
                },
              ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _reasonCtrl,
              decoration: const InputDecoration(
                labelText: 'Reason for Visit *',
                hintText: 'e.g., Annual exam, Vaccine booster, Recheck',
                prefixIcon: Icon(Icons.medical_information_outlined),
              ),
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? 'Enter reason for visit' : null,
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: InkWell(
                    borderRadius: BorderRadius.circular(14),
                    onTap: _pickDate,
                    child: InputDecorator(
                      decoration: const InputDecoration(
                        labelText: 'Date',
                        suffixIcon: Icon(Icons.calendar_today_outlined, size: 18),
                      ),
                      child: Text(DateFormat('MMM d, y').format(_dateTime)),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: InkWell(
                    borderRadius: BorderRadius.circular(14),
                    onTap: _pickTime,
                    child: InputDecorator(
                      decoration: const InputDecoration(
                        labelText: 'Time',
                        suffixIcon: Icon(Icons.schedule_outlined, size: 18),
                      ),
                      child: Text(DateFormat('h:mm a').format(_dateTime)),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _clinicCtrl,
              decoration: const InputDecoration(
                labelText: 'Clinic Name',
                prefixIcon: Icon(Icons.local_hospital_outlined),
              ),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _vetCtrl,
              decoration: const InputDecoration(
                labelText: 'Veterinarian Name',
                prefixIcon: Icon(Icons.person_outline_rounded),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _costCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Cost (\$)',
                      hintText: 'e.g., 95.00',
                      prefixIcon: Icon(Icons.payments_outlined),
                    ),
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: DropdownButtonFormField<VetVisitStatus>(
                    initialValue: _status,
                    decoration: const InputDecoration(
                      labelText: 'Status',
                    ),
                    items: VetVisitStatus.values
                        .map((s) => DropdownMenuItem(value: s, child: Text(s.label)))
                        .toList(),
                    onChanged: (v) {
                      if (v != null) setState(() => _status = v);
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _notesCtrl,
              maxLines: 4,
              decoration: const InputDecoration(
                labelText: 'Questions / Visit Notes',
                hintText: 'Write questions to ask or follow-up instructions...',
              ),
            ),
            const SizedBox(height: 22),
            FilledButton(
              onPressed: _saving ? null : _save,
              style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(50)),
              child: Text(_isEditing ? 'Save Changes' : 'Save Vet Visit'),
            ),
          ],
        ),
      ),
    );
  }
}
