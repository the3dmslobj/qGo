import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_icons.dart';
import '../../../core/theme/qgo_colors.dart';
import '../../../core/theme/status_colors.dart';
import '../../../core/theme/tokens.dart';
import '../../../core/widgets/cobalt_top.dart';
import '../../../core/widgets/kicker.dart';
import '../../../core/widgets/state_views.dart';
import '../../stalls/domain/stall.dart';
import '../data/staff_repository.dart';
import '../domain/staff_errors.dart';
import 'staff_providers.dart';
import 'widgets/invite_codes_section.dart';

// Database limits (check constraints on `stalls`).
const _minCapacity = 1;
const _maxCapacity = 100;
const _minPrep = 0;
const _maxPrep = 120;
const _prepStep = 5;

/// Next prep time up: the next multiple of 5 (8 → 10, 10 → 15).
int nextPrepMinutes(int minutes) =>
    ((minutes ~/ _prepStep + 1) * _prepStep).clamp(_minPrep, _maxPrep);

/// Next prep time down: the previous multiple of 5 (8 → 5, 10 → 5).
int previousPrepMinutes(int minutes) =>
    (minutes % _prepStep == 0
            ? minutes - _prepStep
            : minutes - minutes % _prepStep)
        .clamp(_minPrep, _maxPrep);

/// The three stall columns staff can change.
enum _Field { paused, slotCapacity, prepMinutes }

Object _read(Stall stall, _Field field) => switch (field) {
  _Field.paused => stall.paused,
  _Field.slotCapacity => stall.slotCapacity,
  _Field.prepMinutes => stall.prepMinutes,
};

/// A value shown before the live stall has it. [base] is what was shown
/// when it was changed, so a different value from someone else wins.
class _Pending {
  const _Pending(this.value, this.base);

  final Object value;
  final Object base;
}

/// Staff "Capacity" tab: pause orders, orders per slot, prep time and
/// invite codes for new staff.
class StaffSettingsScreen extends ConsumerStatefulWidget {
  const StaffSettingsScreen({super.key});

  @override
  ConsumerState<StaffSettingsScreen> createState() =>
      _StaffSettingsScreenState();
}

class _StaffSettingsScreenState extends ConsumerState<StaffSettingsScreen> {
  final _pending = <_Field, _Pending>{};
  final _saving = <_Field>{};

  Object _shown(Stall stall, _Field field) =>
      _pending[field]?.value ?? _read(stall, field);

  /// Drops pending values once the live stall has caught up with them, or
  /// once it shows a newer value from someone else after the save finished.
  void _onStall(Stall stall) {
    if (_pending.isEmpty) return;
    final done = [
      for (final MapEntry(key: field, value: p) in _pending.entries)
        if (_read(stall, field) case final live
            when live == p.value ||
                (!_saving.contains(field) && live != p.base))
          field,
    ];
    if (done.isEmpty) return;
    setState(() => done.forEach(_pending.remove));
  }

  Future<void> _save(Stall stall, _Field field, Object value) async {
    setState(() {
      _pending[field] = _Pending(value, _shown(stall, field));
      _saving.add(field);
    });
    try {
      await ref
          .read(staffRepositoryProvider)
          .updateStall(
            stall.id,
            paused: field == _Field.paused ? value as bool : null,
            slotCapacity: field == _Field.slotCapacity ? value as int : null,
            prepMinutes: field == _Field.prepMinutes ? value as int : null,
          );
      if (!mounted) return;
      setState(() {
        _saving.remove(field);
        final live = ref.read(myStallProvider).value;
        if (live == null || _read(live, field) == value) _pending.remove(field);
      });
    } on Object catch (e) {
      if (!mounted) return;
      setState(() {
        _saving.remove(field);
        _pending.remove(field);
      });
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(staffErrorMessage(e))));
    }
  }

  Future<void> _setPaused(Stall stall, bool paused) async {
    if (paused) {
      final ok = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Pause orders?'),
          content: Text(
            'Students won’t be able to order from ${stall.name} '
            'until you resume.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Keep taking orders'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Pause'),
            ),
          ],
        ),
      );
      if (!(ok ?? false) || !mounted) return;
    }
    await _save(stall, _Field.paused, paused);
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(myStallProvider, (_, next) {
      if (next.value case final stall?) _onStall(stall);
    });
    final stall = ref.watch(myStallProvider);
    final s = stall.value;
    // A tab root: the floating nav sits over the bottom of the page.
    final bottom = MediaQuery.paddingOf(context).bottom + Gap.xl;

    return CobaltTopScaffold(
      showBack: false,
      top: _Top(stallName: s?.name),
      slivers: [
        if (s != null)
          SliverToBoxAdapter(child: _settings(context, s, bottom))
        else
          SliverFillRemaining(
            child: Padding(
              padding: EdgeInsets.only(bottom: bottom),
              child: AsyncValueView<Stall?>(
                value: stall,
                onRetry: () => ref.invalidate(myStallProvider),
                isEmpty: (s) => s == null,
                empty: const EmptyState(
                  icon: PhosphorIconsRegular.linkBreak,
                  title: 'You’re not linked to a stall',
                ),
                data: (_) => const SizedBox.shrink(),
              ),
            ),
          ),
      ],
    );
  }

  Widget _settings(BuildContext context, Stall stall, double bottom) {
    final paused = _shown(stall, _Field.paused) as bool;
    final capacity = _shown(stall, _Field.slotCapacity) as int;
    final prep = _shown(stall, _Field.prepMinutes) as int;
    final savingCapacity = _saving.contains(_Field.slotCapacity);
    final savingPrep = _saving.contains(_Field.prepMinutes);
    final theme = Theme.of(context);
    final qgo = context.qgo;

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: kMaxContentWidth),
        child: Padding(
          padding: EdgeInsets.fromLTRB(Gap.screen, 0, Gap.screen, bottom),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (paused) ...[
                const _PausedBanner(),
                const SizedBox(height: Gap.md),
              ],
              _SoftCard(
                child: SwitchListTile(
                  key: const Key('pause-orders'),
                  minTileHeight: TapTarget.staff,
                  contentPadding: const EdgeInsets.fromLTRB(
                    Gap.lg,
                    Gap.xs,
                    Gap.md,
                    Gap.xs,
                  ),
                  value: paused,
                  onChanged: _saving.contains(_Field.paused)
                      ? null
                      : (v) => _setPaused(stall, v),
                  title: Text(
                    'Pause orders',
                    style: theme.textTheme.titleMedium,
                  ),
                  subtitle: Text(
                    'Students can’t order while paused.',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: qgo.mute,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: Gap.xl),
              const _SectionLabel('Orders per slot'),
              _Stepper(
                id: 'capacity',
                value: '$capacity',
                semanticValue: '$capacity orders per slot',
                helper:
                    'Applies to pickup times from now on. '
                    'Orders already booked stay.',
                decrementTooltip: 'Fewer orders per slot',
                incrementTooltip: 'More orders per slot',
                onDecrement: savingCapacity || capacity <= _minCapacity
                    ? null
                    : () => _save(stall, _Field.slotCapacity, capacity - 1),
                onIncrement: savingCapacity || capacity >= _maxCapacity
                    ? null
                    : () => _save(stall, _Field.slotCapacity, capacity + 1),
              ),
              const SizedBox(height: Gap.xl),
              const _SectionLabel('Prep time'),
              _Stepper(
                id: 'prep',
                value: '$prep min',
                semanticValue: '$prep minutes prep time',
                helper: 'Students can’t pick a pickup time sooner than this.',
                decrementTooltip: 'Shorter prep time',
                incrementTooltip: 'Longer prep time',
                onDecrement: savingPrep || prep <= _minPrep
                    ? null
                    : () => _save(
                        stall,
                        _Field.prepMinutes,
                        previousPrepMinutes(prep),
                      ),
                onIncrement: savingPrep || prep >= _maxPrep
                    ? null
                    : () => _save(
                        stall,
                        _Field.prepMinutes,
                        nextPrepMinutes(prep),
                      ),
              ),
              const SizedBox(height: Gap.xl),
              const _SectionLabel('Invite staff'),
              const InviteCodesSection(),
            ],
          ),
        ),
      ),
    );
  }
}

/// The cobalt top: the stall's name as a kicker over the serif title.
class _Top extends StatelessWidget {
  const _Top({required this.stallName});

  final String? stallName;

  @override
  Widget build(BuildContext context) {
    final qgo = context.qgo;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (stallName case final name?) ...[
          Kicker(name, color: qgo.onCobalt),
          const SizedBox(height: Gap.sm),
        ],
        Semantics(
          header: true,
          child: Text(
            'Capacity',
            style: Theme.of(context).textTheme.headlineLarge
                ?.copyWith(color: qgo.onCobalt),
          ),
        ),
      ],
    );
  }
}

/// A rounded soft block on the white sheet.
class _SoftCard extends StatelessWidget {
  const _SoftCard({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: context.qgo.surfaceSoft,
      borderRadius: Radii.card,
      clipBehavior: Clip.antiAlias,
      child: child,
    );
  }
}

class _PausedBanner extends StatelessWidget {
  const _PausedBanner();

  @override
  Widget build(BuildContext context) {
    final tone = context.tone(StatusTone.warning);
    return Semantics(
      liveRegion: true,
      child: Container(
        key: const Key('paused-banner'),
        padding: const EdgeInsets.symmetric(
          horizontal: Gap.lg,
          vertical: Gap.md,
        ),
        decoration: BoxDecoration(
          color: tone.container,
          borderRadius: const BorderRadius.all(Radius.circular(Radii.md)),
        ),
        child: Row(
          children: [
            ExcludeSemantics(
              child: Icon(
                PhosphorIconsRegular.pauseCircle,
                color: tone.onContainer,
              ),
            ),
            const SizedBox(width: Gap.md),
            Expanded(
              child: Text(
                'Orders are paused',
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  color: tone.onContainer,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// − value + with 64dp round buttons, for busy hands. A null callback
/// disables that button (range end, or a save still running).
class _Stepper extends StatelessWidget {
  const _Stepper({
    required this.id,
    required this.value,
    required this.semanticValue,
    required this.helper,
    required this.decrementTooltip,
    required this.incrementTooltip,
    required this.onDecrement,
    required this.onIncrement,
  });

  /// Prefix for the button keys: `<id>-minus`, `<id>-plus`.
  final String id;
  final String value;
  final String semanticValue;
  final String helper;
  final String decrementTooltip;
  final String incrementTooltip;
  final VoidCallback? onDecrement;
  final VoidCallback? onIncrement;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final qgo = context.qgo;
    final buttonStyle = IconButton.styleFrom(
      minimumSize: const Size.square(TapTarget.staff),
      iconSize: 26,
      shape: CircleBorder(side: BorderSide(color: qgo.line)),
      backgroundColor: scheme.surface,
      foregroundColor: scheme.onSurface,
      disabledBackgroundColor: scheme.surface.withValues(alpha: 0.5),
      disabledForegroundColor: scheme.onSurface.withValues(alpha: 0.32),
    );
    return _SoftCard(
      child: Padding(
        padding: const EdgeInsets.all(Gap.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                IconButton(
                  key: Key('$id-minus'),
                  onPressed: onDecrement,
                  tooltip: decrementTooltip,
                  style: buttonStyle,
                  icon: const Icon(PhosphorIconsRegular.minus),
                ),
                Expanded(
                  // Its own node, announced after each − or +.
                  child: Semantics(
                    container: true,
                    liveRegion: true,
                    child: Text(
                      value,
                      key: Key('$id-value'),
                      textAlign: TextAlign.center,
                      style: theme.textTheme.displaySmall?.copyWith(
                        color: scheme.onSurface,
                      ),
                      semanticsLabel: semanticValue,
                    ),
                  ),
                ),
                IconButton(
                  key: Key('$id-plus'),
                  onPressed: onIncrement,
                  tooltip: incrementTooltip,
                  style: buttonStyle,
                  icon: const Icon(PhosphorIconsRegular.plus),
                ),
              ],
            ),
            const SizedBox(height: Gap.md),
            Text(
              helper,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(color: qgo.mute),
            ),
          ],
        ),
      ),
    );
  }
}

/// A small uppercase section label, read out as a heading in its normal
/// case.
class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(Gap.xs, 0, Gap.xs, Gap.sm),
      child: Semantics(
        header: true,
        label: text,
        excludeSemantics: true,
        child: Kicker(text),
      ),
    );
  }
}
