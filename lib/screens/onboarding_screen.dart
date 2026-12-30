import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/pet.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/status_badge.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  static const int _totalPages = 5;

  final PageController _controller = PageController();
  late final TextEditingController _ownerNameCtrl;
  final TextEditingController _petNameCtrl = TextEditingController();
  final TextEditingController _petBreedCtrl = TextEditingController();
  final TextEditingController _petWeightCtrl = TextEditingController();
  final TextEditingController _petAllergiesCtrl = TextEditingController();
  final TextEditingController _vetClinicCtrl = TextEditingController();
  final TextEditingController _vetPhoneCtrl = TextEditingController();

  int _pageIndex = 0;
  late bool _usePounds;
  late bool _autoCheckUpdates;
  PetSpecies _petSpecies = PetSpecies.dog;
  int _petColorValue = AppColors.petTagColors.first.toARGB32();
  bool _isFinishing = false;

  @override
  void initState() {
    super.initState();
    final state = context.read<AppState>();
    _ownerNameCtrl = TextEditingController(text: state.ownerName);
    _usePounds = state.usePounds;
    _autoCheckUpdates = state.autoCheckUpdates;
  }

  @override
  void dispose() {
    _controller.dispose();
    _ownerNameCtrl.dispose();
    _petNameCtrl.dispose();
    _petBreedCtrl.dispose();
    _petWeightCtrl.dispose();
    _petAllergiesCtrl.dispose();
    _vetClinicCtrl.dispose();
    _vetPhoneCtrl.dispose();
    super.dispose();
  }

  List<String> _parseCsv(String raw) => raw
      .split(',')
      .map((s) => s.trim())
      .where((s) => s.isNotEmpty)
      .toList();

  double? _inputWeightToKg(String raw) {
    final parsed = double.tryParse(raw.trim());
    if (parsed == null || parsed <= 0) return null;
    return _usePounds ? (parsed / 2.20462) : parsed;
  }

  Future<void> _finish() async {
    if (_isFinishing) return;
    setState(() => _isFinishing = true);

    Pet? firstPet;
    final petName = _petNameCtrl.text.trim();
    if (petName.isNotEmpty) {
      firstPet = Pet(
        id: '',
        name: petName,
        species: _petSpecies,
        breed: _petBreedCtrl.text.trim(),
        weightKg: _inputWeightToKg(_petWeightCtrl.text),
        allergies: _parseCsv(_petAllergiesCtrl.text),
        vetClinicName: _vetClinicCtrl.text.trim(),
        vetPhone: _vetPhoneCtrl.text.trim(),
        colorValue: _petColorValue,
        createdAt: DateTime.now(),
      );
    }

    await context.read<AppState>().completeOnboarding(
          loadSampleData: false,
          ownerName: _ownerNameCtrl.text.trim(),
          usePounds: _usePounds,
          autoCheckUpdates: _autoCheckUpdates,
          firstPet: firstPet,
        );
    if (mounted) setState(() => _isFinishing = false);
  }

  void _next() {
    FocusScope.of(context).unfocus();
    if (_pageIndex < _totalPages - 1) {
      _controller.nextPage(
        duration: const Duration(milliseconds: 280),
        curve: Curves.easeOutCubic,
      );
    } else {
      _finish();
    }
  }

  void _back() {
    FocusScope.of(context).unfocus();
    if (_pageIndex > 0) {
      _controller.previousPage(
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOutCubic,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final isLast = _pageIndex == _totalPages - 1;
    final petName = _petNameCtrl.text.trim();
    final ownerName = _ownerNameCtrl.text.trim();

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 12, 4),
              child: Row(
                children: [
                  Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color: cs.primaryContainer,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(Icons.pets_rounded, color: cs.primary, size: 20),
                  ),
                  const SizedBox(width: 10),
                  const Text(
                    AppConstants.appName,
                    style: TextStyle(fontWeight: FontWeight.w800, fontSize: 17),
                  ),
                  const Spacer(),
                  if (_pageIndex < 2)
                    TextButton(
                      onPressed: () => _controller.animateToPage(
                        2,
                        duration: const Duration(milliseconds: 280),
                        curve: Curves.easeOutCubic,
                      ),
                      child: const Text('Set Up'),
                    ),
                ],
              ),
            ),
            Expanded(
              child: PageView(
                controller: _controller,
                onPageChanged: (index) => setState(() => _pageIndex = index),
                children: [
                  _buildWelcomeSlide(context),
                  _buildTourSlide(context),
                  _buildPersonalizeSlide(context),
                  _buildFirstPetSlide(context),
                  _buildReadySlide(context, ownerName: ownerName, petName: petName),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(22, 10, 22, 20),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(_totalPages, (i) {
                      final active = i == _pageIndex;
                      return AnimatedContainer(
                        duration: const Duration(milliseconds: 220),
                        margin: const EdgeInsets.symmetric(horizontal: 4),
                        width: active ? 24 : 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color: active ? cs.primary : cs.primary.withValues(alpha: 0.22),
                          borderRadius: BorderRadius.circular(99),
                        ),
                      );
                    }),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      if (_pageIndex > 0) ...[
                        OutlinedButton(
                          onPressed: _isFinishing ? null : _back,
                          child: const Text('Back'),
                        ),
                        const SizedBox(width: 12),
                      ],
                      Expanded(
                        child: FilledButton(
                          onPressed: _isFinishing ? null : _next,
                          style: FilledButton.styleFrom(
                            minimumSize: const Size.fromHeight(50),
                          ),
                          child: _isFinishing
                              ? const SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(strokeWidth: 2),
                                )
                              : Text(
                                  isLast
                                      ? (petName.isNotEmpty
                                          ? 'Start with $petName'
                                          : 'Open VetPocket')
                                      : (_pageIndex == 3 && petName.isEmpty
                                          ? 'Skip for Now'
                                          : 'Next'),
                                ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildWelcomeSlide(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(22, 16, 22, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 108,
              height: 108,
              decoration: BoxDecoration(
                color: AppColors.tealPrimary.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(32),
                border: Border.all(
                  color: AppColors.tealPrimary.withValues(alpha: 0.30),
                  width: 1.5,
                ),
              ),
              child: const Icon(
                Icons.pets_rounded,
                size: 52,
                color: AppColors.tealPrimary,
              ),
            ),
          ),
          const SizedBox(height: 24),
          const StatusBadge(
            label: 'WELCOME • v${AppConstants.appVersion}',
            tone: BadgeTone.primary,
          ),
          const SizedBox(height: 12),
          Text(
            'Meet VetPocket',
            style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.5,
                ),
          ),
          const SizedBox(height: 10),
          Text(
            'Your calm, private companion for tracking every pet\'s medicines, vet visits, and emergency info. Let\'s personalize it in under a minute — starting completely fresh.',
            style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                  color: cs.onSurfaceVariant,
                  height: 1.45,
                ),
          ),
          const SizedBox(height: 20),
          _BulletCard(
            accent: AppColors.tealPrimary,
            items: const [
              (Icons.groups_rounded, 'Supports dogs, cats, birds, reptiles, small pets & more'),
              (Icons.lock_outline_rounded, '100% offline & private — your data stays on your phone'),
              (Icons.system_update_rounded, 'Built-in auto-update checks for beta releases'),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildTourSlide(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(22, 16, 22, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 104,
              height: 104,
              decoration: BoxDecoration(
                color: AppColors.skyInfo.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(32),
                border: Border.all(
                  color: AppColors.skyInfo.withValues(alpha: 0.30),
                  width: 1.5,
                ),
              ),
              child: const Icon(
                Icons.menu_book_rounded,
                size: 48,
                color: AppColors.skyInfo,
              ),
            ),
          ),
          const SizedBox(height: 22),
          const StatusBadge(
            label: 'QUICK TOUR',
            tone: BadgeTone.info,
          ),
          const SizedBox(height: 12),
          Text(
            'How VetPocket Helps',
            style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.5,
                ),
          ),
          const SizedBox(height: 10),
          Text(
            'Everything you need is organized into simple tabs you can use one-handed.',
            style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                  color: cs.onSurfaceVariant,
                  height: 1.45,
                ),
          ),
          const SizedBox(height: 18),
          _BulletCard(
            accent: AppColors.mintSuccess,
            items: const [
              (Icons.checklist_rounded, 'Today tab: tap doses to mark given with exact timestamps (prevents double-dosing!)'),
              (Icons.inventory_2_outlined, 'Meds tab: track dosage, schedules, PRN doses, and refill countdowns'),
              (Icons.event_note_rounded, 'Visits tab: keep upcoming appointments, clinic info, costs & notes'),
              (Icons.medical_services_outlined, 'Emergency Card: microchip ID, allergies, "Do Not Give" alerts & tap-to-call vet'),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildPersonalizeSlide(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(22, 16, 22, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const StatusBadge(
            label: 'STEP 1 OF 2 • PERSONALIZE',
            tone: BadgeTone.primary,
          ),
          const SizedBox(height: 12),
          Text(
            'Make It Yours',
            style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.5,
                ),
          ),
          const SizedBox(height: 8),
          Text(
            'Tell us a couple of quick preferences. You can change these anytime in Settings.',
            style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                  color: cs.onSurfaceVariant,
                  height: 1.4,
                ),
          ),
          const SizedBox(height: 20),
          TextFormField(
            controller: _ownerNameCtrl,
            textCapitalization: TextCapitalization.words,
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(
              labelText: 'What should we call you?',
              hintText: 'e.g., Alex',
              prefixIcon: Icon(Icons.person_outline_rounded),
            ),
          ),
          const SizedBox(height: 20),
          Text(
            'Preferred Weight Unit',
            style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
          ),
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            child: SegmentedButton<bool>(
              segments: const [
                ButtonSegment(
                  value: true,
                  label: Text('Pounds (lb)'),
                  icon: Icon(Icons.monitor_weight_outlined),
                ),
                ButtonSegment(
                  value: false,
                  label: Text('Kilograms (kg)'),
                  icon: Icon(Icons.scale_outlined),
                ),
              ],
              selected: {_usePounds},
              onSelectionChanged: (sel) => setState(() => _usePounds = sel.first),
            ),
          ),
          const SizedBox(height: 20),
          Card(
            child: SwitchListTile(
              value: _autoCheckUpdates,
              onChanged: (v) => setState(() => _autoCheckUpdates = v),
              title: const Text(
                'Auto-check for updates',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
              subtitle: const Text(
                'Checks quietly on launch so you know when new beta updates are ready.',
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFirstPetSlide(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final unit = _usePounds ? 'lb' : 'kg';
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(22, 16, 22, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const StatusBadge(
            label: 'STEP 2 OF 2 • OPTIONAL',
            tone: BadgeTone.primary,
          ),
          const SizedBox(height: 12),
          Text(
            'Add Your First Pet',
            style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.5,
                ),
          ),
          const SizedBox(height: 8),
          Text(
            'No sample pets will be added. Enter your pet below, or skip and add them later from the Pets tab.',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: cs.onSurfaceVariant,
                  height: 1.4,
                ),
          ),
          const SizedBox(height: 16),
          Text('Species', style: Theme.of(context).textTheme.labelLarge),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: PetSpecies.values.map((s) {
              return ChoiceChip(
                label: Text('${s.emoji} ${s.label}'),
                selected: _petSpecies == s,
                onSelected: (_) => setState(() => _petSpecies = s),
              );
            }).toList(),
          ),
          const SizedBox(height: 14),
          Text('Color Tag', style: Theme.of(context).textTheme.labelLarge),
          const SizedBox(height: 8),
          Wrap(
            spacing: 10,
            children: AppColors.petTagColors.map((c) {
              final val = c.toARGB32();
              final selected = _petColorValue == val;
              return GestureDetector(
                onTap: () => setState(() => _petColorValue = val),
                child: Container(
                  width: 30,
                  height: 30,
                  decoration: BoxDecoration(
                    color: c,
                    shape: BoxShape.circle,
                    border: selected
                        ? Border.all(color: cs.onSurface, width: 2.5)
                        : null,
                  ),
                  child: selected
                      ? const Icon(Icons.check_rounded, color: Colors.white, size: 16)
                      : null,
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _petNameCtrl,
            textCapitalization: TextCapitalization.words,
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(
              labelText: 'Pet Name',
              hintText: 'e.g., Buddy, Luna, Kiwi',
              prefixIcon: Icon(Icons.pets_rounded),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                flex: 3,
                child: TextFormField(
                  controller: _petBreedCtrl,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(
                    labelText: 'Breed (opt.)',
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                flex: 2,
                child: TextFormField(
                  controller: _petWeightCtrl,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: InputDecoration(
                    labelText: 'Weight ($unit)',
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _petAllergiesCtrl,
            decoration: const InputDecoration(
              labelText: 'Allergies (opt., comma-separated)',
              prefixIcon: Icon(Icons.warning_amber_rounded),
            ),
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _vetClinicCtrl,
            decoration: const InputDecoration(
              labelText: 'Primary Vet Clinic (opt.)',
              prefixIcon: Icon(Icons.local_hospital_outlined),
            ),
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _vetPhoneCtrl,
            keyboardType: TextInputType.phone,
            decoration: const InputDecoration(
              labelText: 'Vet Phone (opt.)',
              prefixIcon: Icon(Icons.phone_outlined),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildReadySlide(
    BuildContext context, {
    required String ownerName,
    required String petName,
  }) {
    final cs = Theme.of(context).colorScheme;
    final greeting = ownerName.isNotEmpty ? 'You\'re all set, $ownerName!' : 'You\'re all set!';

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(22, 16, 22, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 108,
              height: 108,
              decoration: BoxDecoration(
                color: AppColors.mintSuccess.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(32),
                border: Border.all(
                  color: AppColors.mintSuccess.withValues(alpha: 0.30),
                  width: 1.5,
                ),
              ),
              child: const Icon(
                Icons.check_circle_outline_rounded,
                size: 54,
                color: AppColors.mintSuccess,
              ),
            ),
          ),
          const SizedBox(height: 24),
          const StatusBadge(label: 'FRESH & PERSONALIZED', tone: BadgeTone.success),
          const SizedBox(height: 12),
          Text(
            greeting,
            style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.5,
                ),
          ),
          const SizedBox(height: 10),
          Text(
            petName.isNotEmpty
                ? 'We\'ll start VetPocket cleanly with $petName ready for medicines, vet visits, and emergency info.'
                : 'VetPocket will open completely clean with zero sample data so you can add your pets whenever you\'re ready.',
            style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                  color: cs.onSurfaceVariant,
                  height: 1.45,
                ),
          ),
          const SizedBox(height: 20),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  _SummaryRow(
                    icon: Icons.person_outline_rounded,
                    label: 'Name',
                    value: ownerName.isNotEmpty ? ownerName : 'Not set (optional)',
                  ),
                  const Divider(height: 18),
                  _SummaryRow(
                    icon: Icons.monitor_weight_outlined,
                    label: 'Weight Unit',
                    value: _usePounds ? 'Pounds (lb)' : 'Kilograms (kg)',
                  ),
                  const Divider(height: 18),
                  _SummaryRow(
                    icon: Icons.pets_rounded,
                    label: 'First Pet',
                    value: petName.isNotEmpty
                        ? '${_petSpecies.emoji} $petName'
                        : 'Fresh start (add later)',
                  ),
                  const Divider(height: 18),
                  _SummaryRow(
                    icon: Icons.system_update_rounded,
                    label: 'Auto-Updates',
                    value: _autoCheckUpdates ? 'Enabled' : 'Manual only',
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          Text(
            'Tip: You can replay this guide, update your profile, or optionally load demo pets anytime from Settings.',
            style: TextStyle(fontSize: 12.5, color: cs.onSurfaceVariant, height: 1.4),
          ),
        ],
      ),
    );
  }
}

class _BulletCard extends StatelessWidget {
  final Color accent;
  final List<(IconData, String)> items;

  const _BulletCard({required this.accent, required this.items});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            for (int i = 0; i < items.length; i++) ...[
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color: accent.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(items[i].$1, size: 18, color: accent),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.only(top: 5),
                      child: Text(
                        items[i].$2,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                          height: 1.35,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              if (i < items.length - 1) const Divider(height: 20),
            ],
          ],
        ),
      ),
    );
  }
}

class _SummaryRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _SummaryRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Row(
      children: [
        Icon(icon, size: 19, color: cs.primary),
        const SizedBox(width: 12),
        Text(
          label,
          style: TextStyle(color: cs.onSurfaceVariant, fontSize: 13.5),
        ),
        const Spacer(),
        Flexible(
          child: Text(
            value,
            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }
}
