import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/status_badge.dart';

class _OnboardingSlideData {
  final IconData icon;
  final String badge;
  final String title;
  final String subtitle;
  final List<(IconData, String)> bullets;
  final Color accent;

  const _OnboardingSlideData({
    required this.icon,
    required this.badge,
    required this.title,
    required this.subtitle,
    required this.bullets,
    required this.accent,
  });
}

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final PageController _controller = PageController();
  int _pageIndex = 0;
  bool _loadSamples = true;
  bool _isFinishing = false;

  static const List<_OnboardingSlideData> _slides = [
    _OnboardingSlideData(
      icon: Icons.pets_rounded,
      badge: 'WELCOME • v${AppConstants.appVersion}',
      title: 'Meet VetPocket',
      subtitle:
          'Your calm, organized companion for every pet\'s medicines, vet visits, and health safety — from dogs and cats to birds, reptiles, and small pets.',
      bullets: [
        (Icons.groups_rounded, 'Track unlimited pets of any species with color tags'),
        (Icons.wifi_off_rounded, 'Works 100% offline — no account or cloud needed'),
        (Icons.system_update_rounded, 'Built-in auto-update & check-for-updates (0.1.0 → 0.2.0)'),
      ],
      accent: AppColors.tealPrimary,
    ),
    _OnboardingSlideData(
      icon: Icons.checklist_rounded,
      badge: 'HOW TO USE • STEP 1',
      title: 'Never Double-Dose Again',
      subtitle:
          'Every active medicine appears automatically on your unified Today screen across all pets.',
      bullets: [
        (Icons.touch_app_rounded, 'Tap a dose to mark it given with an exact timestamp'),
        (Icons.pie_chart_outline_rounded, 'Track daily adherence & refill countdown bars'),
        (Icons.undo_rounded, 'Accidentally tapped? Tap again to undo cleanly'),
      ],
      accent: AppColors.mintSuccess,
    ),
    _OnboardingSlideData(
      icon: Icons.event_note_rounded,
      badge: 'HOW TO USE • STEP 2',
      title: 'Keep Vet Visits Organized',
      subtitle:
          'Save upcoming appointments and past visit notes so key details are always ready in the exam room.',
      bullets: [
        (Icons.calendar_month_rounded, 'Separate Upcoming and Past visit timelines'),
        (Icons.payments_outlined, 'Record clinic, vet name, cost, and follow-up notes'),
        (Icons.auto_awesome_rounded, 'Upcoming updates add Visit Prep Checklists & PDFs'),
      ],
      accent: AppColors.skyInfo,
    ),
    _OnboardingSlideData(
      icon: Icons.shield_outlined,
      badge: 'SAFETY FIRST • STEP 3',
      title: 'Emergency Cards & Alerts',
      subtitle:
          'Store critical details once so you (or a pet sitter) can act fast when every second counts.',
      bullets: [
        (Icons.warning_amber_rounded, 'Add allergies & "Do Not Give" items per pet'),
        (Icons.fact_check_outlined, 'VetPocket warns you if a new med matches an allergy'),
        (Icons.phone_in_talk_outlined, 'Open any pet\'s Emergency Card for tap-to-call ER'),
      ],
      accent: AppColors.coralAlert,
    ),
    _OnboardingSlideData(
      icon: Icons.rocket_launch_rounded,
      badge: 'ALL SET',
      title: 'Start Your Way',
      subtitle:
          'Everything stays privately on your Android device. You can replay this tutorial anytime from Settings.',
      bullets: [
        (Icons.lock_outline_rounded, 'Stored locally on-device with zero tracking'),
        (Icons.explore_outlined, 'Load 3 sample pets (Milo, Cleo & Pip) to test right away'),
        (Icons.delete_outline_rounded, 'Clear demo data anytime with one tap in Settings'),
      ],
      accent: AppColors.amberWarn,
    ),
  ];

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _finish({required bool withSamples}) async {
    if (_isFinishing) return;
    setState(() => _isFinishing = true);
    await context
        .read<AppState>()
        .completeOnboarding(loadSampleData: withSamples);
    if (mounted) setState(() => _isFinishing = false);
  }

  void _next() {
    if (_pageIndex < _slides.length - 1) {
      _controller.nextPage(
        duration: const Duration(milliseconds: 280),
        curve: Curves.easeOutCubic,
      );
    } else {
      _finish(withSamples: _loadSamples);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final hasPets = context.watch<AppState>().pets.isNotEmpty;
    final isLast = _pageIndex == _slides.length - 1;

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 12, 4),
              child: Row(
                children: [
                  Row(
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
                    ],
                  ),
                  const Spacer(),
                  if (!isLast)
                    TextButton(
                      onPressed: _isFinishing
                          ? null
                          : () => _controller.animateToPage(
                                _slides.length - 1,
                                duration: const Duration(milliseconds: 300),
                                curve: Curves.easeOutCubic,
                              ),
                      child: const Text('Skip'),
                    ),
                ],
              ),
            ),
            Expanded(
              child: PageView.builder(
                controller: _controller,
                itemCount: _slides.length,
                onPageChanged: (index) => setState(() => _pageIndex = index),
                itemBuilder: (context, index) {
                  final slide = _slides[index];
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
                              color: slide.accent.withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(32),
                              border: Border.all(
                                color: slide.accent.withValues(alpha: 0.30),
                                width: 1.5,
                              ),
                            ),
                            child: Icon(
                              slide.icon,
                              size: 52,
                              color: slide.accent,
                            ),
                          ),
                        ),
                        const SizedBox(height: 24),
                        StatusBadge(label: slide.badge, tone: BadgeTone.primary),
                        const SizedBox(height: 12),
                        Text(
                          slide.title,
                          style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                                fontWeight: FontWeight.w800,
                                letterSpacing: -0.5,
                              ),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          slide.subtitle,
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
                                for (int i = 0; i < slide.bullets.length; i++) ...[
                                  Row(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Container(
                                        width: 34,
                                        height: 34,
                                        decoration: BoxDecoration(
                                          color: slide.accent.withValues(alpha: 0.12),
                                          borderRadius: BorderRadius.circular(10),
                                        ),
                                        child: Icon(
                                          slide.bullets[i].$1,
                                          size: 18,
                                          color: slide.accent,
                                        ),
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Padding(
                                          padding: const EdgeInsets.only(top: 6),
                                          child: Text(
                                            slide.bullets[i].$2,
                                            style: const TextStyle(
                                              fontSize: 14.5,
                                              fontWeight: FontWeight.w500,
                                              height: 1.3,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  if (i < slide.bullets.length - 1)
                                    const Divider(height: 20),
                                ],
                              ],
                            ),
                          ),
                        ),
                        if (isLast && !hasPets) ...[
                          const SizedBox(height: 14),
                          Card(
                            child: SwitchListTile(
                              value: _loadSamples,
                              onChanged: (v) => setState(() => _loadSamples = v),
                              title: const Text(
                                'Include sample pets',
                                style: TextStyle(fontWeight: FontWeight.w700),
                              ),
                              subtitle: const Text(
                                'Adds Milo (dog), Cleo (cat), and Pip (gecko) so you can explore right away.',
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  );
                },
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(22, 10, 22, 20),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(_slides.length, (i) {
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
                          onPressed: _isFinishing
                              ? null
                              : () => _controller.previousPage(
                                    duration: const Duration(milliseconds: 250),
                                    curve: Curves.easeOutCubic,
                                  ),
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
                                      ? (hasPets
                                          ? 'Done'
                                          : _loadSamples
                                              ? 'Explore with Sample Pets'
                                              : 'Start Fresh')
                                      : 'Next',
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
}
