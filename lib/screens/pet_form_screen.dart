import 'dart:io';

import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:provider/provider.dart';

import '../models/pet.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/pet_avatar.dart';

class PetFormScreen extends StatefulWidget {
  final Pet? existing;

  const PetFormScreen({super.key, this.existing});

  @override
  State<PetFormScreen> createState() => _PetFormScreenState();
}

class _PetFormScreenState extends State<PetFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameCtrl;
  late final TextEditingController _breedCtrl;
  late final TextEditingController _weightCtrl;
  late final TextEditingController _microchipCtrl;
  late final TextEditingController _allergiesCtrl;
  late final TextEditingController _doNotGiveCtrl;
  late final TextEditingController _vetClinicCtrl;
  late final TextEditingController _vetPhoneCtrl;
  late final TextEditingController _erNameCtrl;
  late final TextEditingController _erPhoneCtrl;
  late final TextEditingController _notesCtrl;

  late PetSpecies _species;
  late int _colorValue;
  late String _photoPath;
  late bool _notificationsMuted;
  DateTime? _birthDate;
  bool _saving = false;

  bool get _isEditing => widget.existing != null;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _nameCtrl = TextEditingController(text: e?.name ?? '');
    _breedCtrl = TextEditingController(text: e?.breed ?? '');
    final state = context.read<AppState>();
    _weightCtrl = TextEditingController(
      text: state.weightKgToInput(e?.weightKg),
    );
    _microchipCtrl = TextEditingController(text: e?.microchipId ?? '');
    _allergiesCtrl = TextEditingController(text: e?.allergies.join(', ') ?? '');
    _doNotGiveCtrl = TextEditingController(text: e?.doNotGive.join(', ') ?? '');
    _vetClinicCtrl = TextEditingController(text: e?.vetClinicName ?? '');
    _vetPhoneCtrl = TextEditingController(text: e?.vetPhone ?? '');
    _erNameCtrl = TextEditingController(text: e?.emergencyVetName ?? '');
    _erPhoneCtrl = TextEditingController(text: e?.emergencyVetPhone ?? '');
    _notesCtrl = TextEditingController(text: e?.notes ?? '');
    _species = e?.species ?? PetSpecies.dog;
    _colorValue = e?.colorValue ?? AppColors.petTagColors.first.toARGB32();
    _photoPath = e?.photoPath ?? '';
    _notificationsMuted = e?.notificationsMuted ?? false;
    _birthDate = e?.birthDate;
  }

  Future<void> _pickPhoto(ImageSource source) async {
    try {
      final picked = await ImagePicker().pickImage(
        source: source,
        maxWidth: 960,
        maxHeight: 960,
        imageQuality: 85,
      );
      if (picked == null) return;
      final docs = await getApplicationDocumentsDirectory();
      final photosDir = Directory(p.join(docs.path, 'pet_photos'));
      if (!await photosDir.exists()) {
        await photosDir.create(recursive: true);
      }
      final ext = p.extension(picked.path).isEmpty ? '.jpg' : p.extension(picked.path);
      final dest = p.join(photosDir.path, 'pet_${DateTime.now().millisecondsSinceEpoch}$ext');
      await File(picked.path).copy(dest);
      PetAvatar.invalidatePath(dest);
      if (mounted) setState(() => _photoPath = dest);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not pick photo: $e')),
        );
      }
    }
  }

  @override
  void dispose() {
    for (final c in [
      _nameCtrl,
      _breedCtrl,
      _weightCtrl,
      _microchipCtrl,
      _allergiesCtrl,
      _doNotGiveCtrl,
      _vetClinicCtrl,
      _vetPhoneCtrl,
      _erNameCtrl,
      _erPhoneCtrl,
      _notesCtrl,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  List<String> _parseCsv(String raw) => raw
      .split(',')
      .map((s) => s.trim())
      .where((s) => s.isNotEmpty)
      .toList();

  Future<void> _pickBirthDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _birthDate ?? DateTime(now.year - 2, now.month, now.day),
      firstDate: DateTime(1980),
      lastDate: now,
    );
    if (picked != null) {
      setState(() => _birthDate = picked);
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate() || _saving) return;
    setState(() => _saving = true);

    final state = context.read<AppState>();
    final weight = state.weightInputToKg(_weightCtrl.text);
    final pet = Pet(
      id: widget.existing?.id ?? '',
      name: _nameCtrl.text.trim(),
      species: _species,
      breed: _breedCtrl.text.trim(),
      birthDate: _birthDate,
      weightKg: weight,
      microchipId: _microchipCtrl.text.trim(),
      allergies: _parseCsv(_allergiesCtrl.text),
      doNotGive: _parseCsv(_doNotGiveCtrl.text),
      vetClinicName: _vetClinicCtrl.text.trim(),
      vetPhone: _vetPhoneCtrl.text.trim(),
      emergencyVetName: _erNameCtrl.text.trim(),
      emergencyVetPhone: _erPhoneCtrl.text.trim(),
      notes: _notesCtrl.text.trim(),
      colorValue: _colorValue,
      photoPath: _photoPath,
      notificationsMuted: _notificationsMuted,
      createdAt: widget.existing?.createdAt ?? DateTime.now(),
    );

    await context.read<AppState>().savePet(pet);
    if (mounted) Navigator.of(context).pop();
  }

  Future<void> _delete() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Delete ${widget.existing!.name}?'),
        content: const Text(
          'This will also remove all medications, dose logs, and vet visits linked to this pet.',
        ),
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
      await context.read<AppState>().deletePet(widget.existing!.id);
      if (mounted) Navigator.of(context).popUntil((r) => r.isFirst);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final hasPhoto = PetAvatar.fileExistsCached(_photoPath);
    final dpr = MediaQuery.devicePixelRatioOf(context);
    final previewPx = (88 * dpr).round().clamp(88, 512);
    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditing ? 'Edit Pet' : 'Add Pet'),
        actions: [
          if (_isEditing)
            IconButton(
              tooltip: 'Delete Pet',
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
            Center(
              child: Column(
                children: [
                  Container(
                    width: 88,
                    height: 88,
                    decoration: BoxDecoration(
                      color: Color(_colorValue).withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(28),
                      border: Border.all(
                        color: Color(_colorValue).withValues(alpha: 0.5),
                        width: 2,
                      ),
                    ),
                    clipBehavior: Clip.antiAlias,
                    alignment: Alignment.center,
                    child: hasPhoto
                        ? Image.file(
                            File(_photoPath),
                            width: 88,
                            height: 88,
                            cacheWidth: previewPx,
                            cacheHeight: previewPx,
                            fit: BoxFit.cover,
                            errorBuilder: (_, _, _) => Text(
                              _species.emoji,
                              style: const TextStyle(fontSize: 42),
                            ),
                          )
                        : Text(_species.emoji, style: const TextStyle(fontSize: 42)),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    alignment: WrapAlignment.center,
                    children: [
                      OutlinedButton.icon(
                        onPressed: () => _pickPhoto(ImageSource.camera),
                        icon: const Icon(Icons.photo_camera_outlined, size: 17),
                        label: const Text('Camera'),
                      ),
                      OutlinedButton.icon(
                        onPressed: () => _pickPhoto(ImageSource.gallery),
                        icon: const Icon(Icons.photo_library_outlined, size: 17),
                        label: const Text('Gallery'),
                      ),
                      if (_photoPath.isNotEmpty)
                        TextButton.icon(
                          onPressed: () => setState(() => _photoPath = ''),
                          icon: const Icon(Icons.close_rounded, size: 17),
                          label: const Text('Remove'),
                        ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Text('Species', style: Theme.of(context).textTheme.labelLarge),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: PetSpecies.values.map((s) {
                final selected = _species == s;
                return ChoiceChip(
                  label: Text('${s.emoji} ${s.label}'),
                  selected: selected,
                  onSelected: (_) => setState(() => _species = s),
                );
              }).toList(),
            ),
            const SizedBox(height: 16),
            Text('Color Tag', style: Theme.of(context).textTheme.labelLarge),
            const SizedBox(height: 8),
            Wrap(
              spacing: 10,
              children: AppColors.petTagColors.map((c) {
                final val = c.toARGB32();
                final selected = _colorValue == val;
                return GestureDetector(
                  onTap: () => setState(() => _colorValue = val),
                  child: Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color: c,
                      shape: BoxShape.circle,
                      border: selected
                          ? Border.all(color: cs.onSurface, width: 3)
                          : null,
                    ),
                    child: selected
                        ? const Icon(Icons.check_rounded, color: Colors.white, size: 18)
                        : null,
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 10),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              value: _notificationsMuted,
              onChanged: (v) => setState(() => _notificationsMuted = v),
              title: const Text('Mute reminders for this pet'),
              subtitle: const Text('Skips dose, meal & vet visit notifications for this pet'),
            ),
            const SizedBox(height: 18),
            TextFormField(
              controller: _nameCtrl,
              decoration: const InputDecoration(
                labelText: 'Pet Name *',
                prefixIcon: Icon(Icons.pets_rounded),
              ),
              textCapitalization: TextCapitalization.words,
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? 'Please enter a name' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _breedCtrl,
              decoration: const InputDecoration(
                labelText: 'Breed / Variety',
                hintText: 'e.g., Golden Retriever, Leopard Gecko',
              ),
              textCapitalization: TextCapitalization.words,
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _weightCtrl,
                    decoration: InputDecoration(
                      labelText: 'Weight (${context.watch<AppState>().weightUnitLabel})',
                      hintText: context.watch<AppState>().usePounds ? 'e.g., 12.5' : 'e.g., 4.5',
                    ),
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: InkWell(
                    borderRadius: BorderRadius.circular(14),
                    onTap: _pickBirthDate,
                    child: InputDecorator(
                      decoration: const InputDecoration(
                        labelText: 'Birthday',
                        suffixIcon: Icon(Icons.calendar_today_outlined, size: 18),
                      ),
                      child: Text(
                        _birthDate == null
                            ? 'Optional'
                            : DateFormat('MMM d, y').format(_birthDate!),
                        style: TextStyle(
                          color: _birthDate == null ? cs.onSurfaceVariant : null,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _microchipCtrl,
              decoration: const InputDecoration(
                labelText: 'Microchip ID',
                prefixIcon: Icon(Icons.badge_outlined),
              ),
            ),
            const SizedBox(height: 20),
            Text(
              'Safety & Allergies',
              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: AppColors.coralAlert,
                  ),
            ),
            const SizedBox(height: 8),
            TextFormField(
              controller: _allergiesCtrl,
              decoration: const InputDecoration(
                labelText: 'Allergies (comma-separated)',
                hintText: 'e.g., Penicillin, Chicken meal',
              ),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _doNotGiveCtrl,
              decoration: const InputDecoration(
                labelText: 'Do Not Give (comma-separated)',
                hintText: 'e.g., Ibuprofen, Permethrin',
              ),
            ),
            const SizedBox(height: 20),
            Text(
              'Vet & Emergency Contacts',
              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
            ),
            const SizedBox(height: 8),
            TextFormField(
              controller: _vetClinicCtrl,
              decoration: const InputDecoration(
                labelText: 'Primary Vet Clinic',
              ),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _vetPhoneCtrl,
              decoration: const InputDecoration(
                labelText: 'Primary Vet Phone',
                prefixIcon: Icon(Icons.phone_outlined),
              ),
              keyboardType: TextInputType.phone,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _erNameCtrl,
              decoration: const InputDecoration(
                labelText: 'Emergency 24/7 Vet Name',
              ),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _erPhoneCtrl,
              decoration: const InputDecoration(
                labelText: 'Emergency Vet Phone',
                prefixIcon: Icon(Icons.local_hospital_outlined),
              ),
              keyboardType: TextInputType.phone,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _notesCtrl,
              maxLines: 3,
              decoration: const InputDecoration(
                labelText: 'Care Notes',
                hintText: 'e.g., Loves pills hidden in pumpkin puree',
              ),
            ),
            const SizedBox(height: 22),
            FilledButton(
              onPressed: _saving ? null : _save,
              style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(50)),
              child: Text(_isEditing ? 'Save Changes' : 'Create Pet Profile'),
            ),
          ],
        ),
      ),
    );
  }
}
