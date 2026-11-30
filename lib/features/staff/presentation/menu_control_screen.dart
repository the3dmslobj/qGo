import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_icons.dart';
import '../../../core/theme/status_colors.dart';
import '../../../core/theme/tokens.dart';
import '../../../core/utils/money.dart';
import '../../../core/widgets/state_views.dart';
import '../../../core/widgets/tone_chip.dart';
import '../../stalls/domain/menu_item.dart';
import '../../stalls/presentation/stall_providers.dart';
import '../data/staff_repository.dart';
import '../domain/staff_errors.dart';
import 'staff_providers.dart';

/// Staff "Menu" tab: one switch per dish to mark it sold out (or back).
class StaffMenuScreen extends ConsumerStatefulWidget {
  const StaffMenuScreen({super.key});

  @override
  ConsumerState<StaffMenuScreen> createState() => _StaffMenuScreenState();
}

class _StaffMenuScreenState extends ConsumerState<StaffMenuScreen> {
  /// What a dish's switch shows until the live menu catches up, by item id.
  final _overrides = <String, bool>{};

  /// Items whose `setItemAvailable` call is still running.
  final _saving = <String>{};

  /// Drops overrides the live menu now agrees with (or whose dish is gone).
  void _onMenu(List<MenuItem> items) {
    if (_overrides.isEmpty) return;
    final live = {for (final item in items) item.id: item.available};
    final caughtUp = [
      for (final MapEntry(key: id, value: wanted) in _overrides.entries)
        if (live[id] == wanted || !live.containsKey(id)) id,
    ];
    if (caughtUp.isEmpty) return;
    setState(() => caughtUp.forEach(_overrides.remove));
  }

  Future<void> _toggle(String stallId, MenuItem item, bool available) async {
    setState(() {
      _overrides[item.id] = available;
      _saving.add(item.id);
    });
    try {
      await ref
          .read(staffRepositoryProvider)
          .setItemAvailable(item.id, available: available);
      if (!mounted) return;
      setState(() {
        _saving.remove(item.id);
        // The live menu may already show the change.
        final live = ref
            .read(stallMenuProvider(stallId))
            .value
            ?.where((i) => i.id == item.id)
            .firstOrNull;
        if (live == null || live.available == available) {
          _overrides.remove(item.id);
        }
      });
    } on Object catch (e) {
      if (!mounted) return;
      setState(() {
        _saving.remove(item.id);
        _overrides.remove(item.id);
      });
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(staffErrorMessage(e))));
    }
  }

  @override
  Widget build(BuildContext context) {
    final stallId = ref.watch(staffStallIdProvider);

    if (stallId == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Menu')),
        body: const EmptyState(
          icon: PhosphorIconsRegular.linkBreak,
          title: 'You’re not linked to a stall',
        ),
      );
    }

    ref.listen(stallMenuProvider(stallId), (_, next) {
      if (next.value case final items?) _onMenu(items);
    });
    final menu = ref.watch(stallMenuProvider(stallId));

    return Scaffold(
      appBar: AppBar(title: const Text('Menu')),
      body: AsyncValueView<List<MenuItem>>(
        value: menu,
        onRetry: () => ref.invalidate(stallMenuProvider(stallId)),
        isEmpty: (items) => items.isEmpty,
        empty: const EmptyState(
          icon: PhosphorIconsRegular.forkKnife,
          title: 'No dishes yet',
          message: 'Add dishes in the Supabase dashboard.',
        ),
        data: (items) => _MenuList(
          sections: groupByCategory(items),
          overrides: _overrides,
          saving: _saving,
          onChanged: (item, available) => _toggle(stallId, item, available),
        ),
      ),
    );
  }
}

class _MenuList extends StatelessWidget {
  const _MenuList({
    required this.sections,
    required this.overrides,
    required this.saving,
    required this.onChanged,
  });

  final List<MenuSection> sections;
  final Map<String, bool> overrides;
  final Set<String> saving;
  final void Function(MenuItem item, bool available) onChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: kMaxContentWidth),
        child: ListView(
          padding: const EdgeInsets.symmetric(vertical: Gap.lg),
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: Gap.screen),
              child: Text(
                'Switch a dish off when it runs out. '
                'Students see “Sold out” straight away.',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ),
            for (final section in sections) ...[
              const SizedBox(height: Gap.xl),
              _SectionLabel(section.category),
              for (final item in section.items)
                _DishSwitch(
                  key: ValueKey('dish-${item.id}'),
                  item: item,
                  available: overrides[item.id] ?? item.available,
                  saving: saving.contains(item.id),
                  onChanged: (available) => onChanged(item, available),
                ),
            ],
          ],
        ),
      ),
    );
  }
}

class _DishSwitch extends StatelessWidget {
  const _DishSwitch({
    super.key,
    required this.item,
    required this.available,
    required this.saving,
    required this.onChanged,
  });

  final MenuItem item;
  final bool available;
  final bool saving;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return SwitchListTile(
      minTileHeight: TapTarget.staff,
      value: available,
      onChanged: saving ? null : onChanged,
      title: Text(item.name),
      subtitle: Wrap(
        spacing: Gap.sm,
        runSpacing: Gap.xs,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Text(formatBaht(item.priceCents)),
          if (!available)
            const ToneChip(label: 'Sold out', tone: StatusTone.neutral),
        ],
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(Gap.screen, 0, Gap.screen, Gap.sm),
      child: Semantics(
        header: true,
        child: Text(
          text,
          style: theme.textTheme.labelLarge?.copyWith(
            color: theme.colorScheme.primary,
          ),
        ),
      ),
    );
  }
}
