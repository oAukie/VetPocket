import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../state/app_state.dart';

class _TodayCardMeta {
  final String label;
  final String subtitle;
  final IconData icon;

  const _TodayCardMeta({
    required this.label,
    required this.subtitle,
    required this.icon,
  });
}

const Map<String, _TodayCardMeta> _cardCatalog = {
  'hero': _TodayCardMeta(
    label: 'Adherence Summary',
    subtitle: 'Daily progress bar & greeting',
    icon: Icons.insights_rounded,
  ),
  'pet_switcher': _TodayCardMeta(
    label: 'Pet Switcher Strip',
    subtitle: 'Quickly filter Today by pet',
    icon: Icons.pets_rounded,
  ),
  'quick_actions': _TodayCardMeta(
    label: 'Quick Actions Bar',
    subtitle: 'One-tap log shortcuts',
    icon: Icons.bolt_rounded,
  ),
  'routines': _TodayCardMeta(
    label: 'One-Tap Routines',
    subtitle: 'Bundled morning & evening care',
    icon: Icons.playlist_play_rounded,
  ),
  'food_water': _TodayCardMeta(
    label: 'Food & Water Today',
    subtitle: 'Meals & bowl refill status',
    icon: Icons.restaurant_outlined,
  ),
  'meds': _TodayCardMeta(
    label: "Today's Medicines",
    subtitle: 'Scheduled dose checklist',
    icon: Icons.medication_outlined,
  ),
  'tasks': _TodayCardMeta(
    label: 'Due Care Tasks',
    subtitle: 'Overdue & upcoming chores',
    icon: Icons.task_alt_rounded,
  ),
  'digest': _TodayCardMeta(
    label: 'Weekly Care Digest',
    subtitle: '7-day snapshot of pet care',
    icon: Icons.calendar_view_week_rounded,
  ),
  'alerts': _TodayCardMeta(
    label: 'Health & Refill Alerts',
    subtitle: 'Weight shifts, refills & appetite',
    icon: Icons.notifications_active_outlined,
  ),
  'heatmap': _TodayCardMeta(
    label: '28-Day Heatmap',
    subtitle: 'Dose adherence consistency grid',
    icon: Icons.grid_view_rounded,
  ),
};

_TodayCardMeta _metaForKey(String key) {
  return _cardCatalog[key] ??
      _TodayCardMeta(
        label: key,
        subtitle: 'Dashboard card',
        icon: Icons.dashboard_customize_outlined,
      );
}

Future<void> showTodayCustomizeSheet(BuildContext context) {
  final state = context.read<AppState>();
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (_) => _TodayCustomizeSheetBody(
      initialOrder: state.todayCardOrder,
      initialHidden: state.hiddenTodayCards,
    ),
  );
}

class _TodayCustomizeSheetBody extends StatefulWidget {
  final List<String> initialOrder;
  final Set<String> initialHidden;

  const _TodayCustomizeSheetBody({
    required this.initialOrder,
    required this.initialHidden,
  });

  @override
  State<_TodayCustomizeSheetBody> createState() =>
      _TodayCustomizeSheetBodyState();
}

class _TodayCustomizeSheetBodyState extends State<_TodayCustomizeSheetBody> {
  late List<String> _order;
  late Set<String> _hidden;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _order = List<String>.from(widget.initialOrder);
    for (final key in AppState.defaultTodayCardOrder) {
      if (!_order.contains(key)) {
        _order.add(key);
      }
    }
    _hidden = Set<String>.from(widget.initialHidden);
  }

  Future<void> _resetDefault() async {
    setState(() {
      _order = List<String>.from(AppState.defaultTodayCardOrder);
      _hidden = {};
    });
    await context.read<AppState>().setTodayLayout(
          order: _order,
          hidden: _hidden,
        );
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    await context.read<AppState>().setTodayLayout(
          order: _order,
          hidden: _hidden,
        );
    if (mounted) {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final visibleCount = _order.where((k) => !_hidden.contains(k)).length;
    final maxHeight = MediaQuery.sizeOf(context).height * 0.78;

    return ConstrainedBox(
      constraints: BoxConstraints(maxHeight: maxHeight),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
            child: Row(
              children: [
                Icon(Icons.dashboard_customize_outlined, color: cs.primary),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Customize Today',
                        style:
                            Theme.of(context).textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.w800,
                                ),
                      ),
                      Text(
                        'Drag to reorder • $visibleCount of ${_order.length} visible',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: cs.onSurfaceVariant,
                            ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          Flexible(
            child: ReorderableListView.builder(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              buildDefaultDragHandles: false,
              itemCount: _order.length,
              onReorderItem: (oldIndex, newIndex) {
                setState(() {
                  final moved = _order.removeAt(oldIndex);
                  _order.insert(newIndex, moved);
                });
              },
              itemBuilder: (ctx, index) {
                final key = _order[index];
                final meta = _metaForKey(key);
                final isVisible = !_hidden.contains(key);

                return Padding(
                  key: ValueKey(key),
                  padding: const EdgeInsets.symmetric(vertical: 3),
                  child: Material(
                    color: cs.surface,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                      side: BorderSide(
                        color: cs.outlineVariant.withValues(alpha: 0.6),
                      ),
                    ),
                    child: ListTile(
                      contentPadding: const EdgeInsets.only(left: 8, right: 10),
                      leading: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          ReorderableDragStartListener(
                            index: index,
                            child: Padding(
                              padding: const EdgeInsets.all(6),
                              child: Icon(
                                Icons.drag_handle_rounded,
                                color: cs.onSurfaceVariant,
                              ),
                            ),
                          ),
                          const SizedBox(width: 2),
                          Container(
                            width: 36,
                            height: 36,
                            decoration: BoxDecoration(
                              color: isVisible
                                  ? cs.primaryContainer
                                  : cs.surfaceContainerHighest,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Icon(
                              meta.icon,
                              size: 19,
                              color: isVisible
                                  ? cs.primary
                                  : cs.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                      title: Text(
                        meta.label,
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          color: isVisible
                              ? cs.onSurface
                              : cs.onSurfaceVariant,
                        ),
                      ),
                      subtitle: Text(
                        meta.subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(ctx).textTheme.bodySmall?.copyWith(
                              color: cs.onSurfaceVariant,
                            ),
                      ),
                      trailing: Switch(
                        value: isVisible,
                        onChanged: (val) {
                          setState(() {
                            if (val) {
                              _hidden.remove(key);
                            } else {
                              _hidden.add(key);
                            }
                          });
                        },
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          const Divider(height: 1),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
            child: Row(
              children: [
                TextButton.icon(
                  onPressed: _saving ? null : _resetDefault,
                  icon: const Icon(Icons.restart_alt_rounded, size: 18),
                  label: const Text('Reset Default'),
                ),
                const Spacer(),
                TextButton(
                  onPressed: _saving ? null : () => Navigator.of(context).pop(),
                  child: const Text('Cancel'),
                ),
                const SizedBox(width: 8),
                FilledButton.icon(
                  onPressed: _saving ? null : _save,
                  icon: const Icon(Icons.check_rounded, size: 18),
                  label: const Text('Save'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
