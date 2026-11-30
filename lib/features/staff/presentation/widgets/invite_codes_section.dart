import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_icons.dart';
import '../../../../core/theme/qgo_colors.dart';
import '../../../../core/theme/tokens.dart';
import '../../data/staff_repository.dart';
import '../../domain/staff_errors.dart';
import '../../domain/staff_invite.dart';
import '../staff_providers.dart';

/// "Invite staff" on the Capacity screen: the stall's active invite codes,
/// with copy and turn off, plus buttons for a random or a chosen new code.
class InviteCodesSection extends ConsumerStatefulWidget {
  const InviteCodesSection({super.key});

  @override
  ConsumerState<InviteCodesSection> createState() => _InviteCodesSectionState();
}

class _InviteCodesSectionState extends ConsumerState<InviteCodesSection> {
  bool _busy = false;

  StaffRepository get _repo => ref.read(staffRepositoryProvider);

  void _snack(String message, {SnackBarAction? action}) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message), action: action));
  }

  Future<void> _copy(String code) async {
    await Clipboard.setData(ClipboardData(text: code));
    unawaited(HapticFeedback.selectionClick());
    if (mounted) _snack('Copied $code');
  }

  void _added(String code) {
    ref.invalidate(stallInvitesProvider);
    unawaited(HapticFeedback.lightImpact());
    _snack(
      'Code $code added',
      action: SnackBarAction(label: 'Copy', onPressed: () => _copy(code)),
    );
  }

  Future<void> _addRandom() async {
    setState(() => _busy = true);
    try {
      final code = await _repo.createInvite();
      if (mounted) _added(code);
    } on Object catch (e) {
      if (mounted) _snack(staffErrorMessage(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _addChosen() async {
    final code = await showDialog<String>(
      context: context,
      builder: (_) => _ChooseCodeDialog(
        create: (code) async {
          try {
            return (code: await _repo.createInvite(code: code), error: null);
          } on Object catch (e) {
            return (code: null, error: staffErrorMessage(e));
          }
        },
      ),
    );
    if (code != null && mounted) _added(code);
  }

  Future<void> _turnOff(String code) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Turn off $code?'),
        content: const Text(
          'Nobody new can join with this code. '
          'People who already joined stay staff.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Keep it'),
          ),
          FilledButton(
            key: const Key('confirm-turn-off-invite'),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Turn off'),
          ),
        ],
      ),
    );
    if (!(ok ?? false) || !mounted) return;
    setState(() => _busy = true);
    try {
      await _repo.revokeInvite(code);
      ref.invalidate(stallInvitesProvider);
      if (mounted) _snack('$code turned off');
    } on Object catch (e) {
      if (mounted) _snack(staffErrorMessage(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final qgo = context.qgo;
    final invites = ref.watch(stallInvitesProvider);
    final muted = theme.textTheme.bodyMedium?.copyWith(color: qgo.mute);
    const actionSize = Size(0, TapTarget.staff);

    return Material(
      color: qgo.surfaceSoft,
      borderRadius: Radii.card,
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.all(Gap.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Give a code to a new team member. They enter it in '
              'Profile → Join as stall staff.',
              style: muted,
            ),
            const SizedBox(height: Gap.md),
            switch (invites) {
              AsyncData(:final value) when value.isEmpty => Padding(
                padding: const EdgeInsets.symmetric(vertical: Gap.sm),
                child: Text(
                  'No active codes yet.',
                  key: const Key('invites-empty'),
                  style: theme.textTheme.titleSmall,
                ),
              ),
              AsyncData(:final value) => Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final invite in value)
                    Padding(
                      padding: const EdgeInsets.only(bottom: Gap.sm),
                      child: _InviteRow(
                        code: invite.code,
                        enabled: !_busy,
                        onCopy: () => _copy(invite.code),
                        onTurnOff: () => _turnOff(invite.code),
                      ),
                    ),
                ],
              ),
              AsyncError() => Row(
                children: [
                  Expanded(
                    child: Text('Couldn’t load the codes.', style: muted),
                  ),
                  TextButton(
                    onPressed: () => ref.invalidate(stallInvitesProvider),
                    child: const Text('Retry'),
                  ),
                ],
              ),
              _ => const Padding(
                padding: EdgeInsets.symmetric(vertical: Gap.md),
                child: Center(
                  child: SizedBox.square(
                    dimension: 24,
                    child: CircularProgressIndicator(strokeWidth: 2.5),
                  ),
                ),
              ),
            },
            const SizedBox(height: Gap.md),
            Wrap(
              spacing: Gap.sm,
              runSpacing: Gap.sm,
              children: [
                FilledButton.icon(
                  key: const Key('invite-random'),
                  onPressed: _busy ? null : _addRandom,
                  style: FilledButton.styleFrom(minimumSize: actionSize),
                  icon: const Icon(PhosphorIconsRegular.plus),
                  label: const Text('New random code'),
                ),
                FilledButton.icon(
                  key: const Key('invite-custom'),
                  onPressed: _busy ? null : _addChosen,
                  style: FilledButton.styleFrom(
                    minimumSize: actionSize,
                    backgroundColor: scheme.surface,
                    foregroundColor: scheme.onSurface,
                    side: BorderSide(color: qgo.line),
                  ),
                  icon: const Icon(PhosphorIconsRegular.notePencil),
                  label: const Text('Choose a code'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// One code: big, letter-spaced and selectable, with copy and turn off. The
/// buttons move under the code when large text leaves no room beside it.
class _InviteRow extends StatelessWidget {
  const _InviteRow({
    required this.code,
    required this.enabled,
    required this.onCopy,
    required this.onTurnOff,
  });

  final String code;
  final bool enabled;
  final VoidCallback onCopy;
  final VoidCallback onTurnOff;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final qgo = context.qgo;
    return Container(
      key: Key('invite-$code'),
      padding: const EdgeInsets.fromLTRB(Gap.md, Gap.xs, 0, Gap.xs),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: const BorderRadius.all(Radius.circular(Radii.md)),
      ),
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(vertical: Gap.sm),
            child: SelectableText(
              code,
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w700,
                fontFeatures: const [FontFeature.tabularFigures()],
                letterSpacing: 2,
              ),
              semanticsLabel: 'Invite code ${code.split('').join(' ')}',
            ),
          ),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(
                key: Key('copy-$code'),
                onPressed: onCopy,
                tooltip: 'Copy $code',
                color: qgo.mute,
                icon: const Icon(PhosphorIconsRegular.copy),
              ),
              IconButton(
                key: Key('turn-off-$code'),
                onPressed: enabled ? onTurnOff : null,
                tooltip: 'Turn off $code',
                color: qgo.mute,
                icon: const Icon(PhosphorIconsRegular.prohibit),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// The result of trying to create a chosen code: the stored code, or the
/// message to show under the field.
typedef CreateInviteResult = ({String? code, String? error});

/// Asks for a code, checks it as you type, and creates it. Pops with the
/// stored code; server errors (e.g. already used) show under the field.
class _ChooseCodeDialog extends StatefulWidget {
  const _ChooseCodeDialog({required this.create});

  final Future<CreateInviteResult> Function(String code) create;

  @override
  State<_ChooseCodeDialog> createState() => _ChooseCodeDialogState();
}

class _ChooseCodeDialogState extends State<_ChooseCodeDialog> {
  final _controller = TextEditingController();
  bool _touched = false;
  bool _saving = false;
  String? _serverError;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() => _touched = true);
    if (inviteCodeProblem(_controller.text) != null) return;
    setState(() {
      _saving = true;
      _serverError = null;
    });
    final result = await widget.create(normalizeInviteCode(_controller.text));
    if (!mounted) return;
    if (result.code case final code?) {
      Navigator.pop(context, code);
      return;
    }
    setState(() {
      _saving = false;
      _serverError = result.error;
    });
  }

  @override
  Widget build(BuildContext context) {
    final problem = _touched ? inviteCodeProblem(_controller.text) : null;
    final length = normalizeInviteCode(_controller.text).length;
    return AlertDialog(
      title: const Text('Choose a code'),
      content: SizedBox(
        width: 360,
        child: TextField(
          key: const Key('invite-code-field'),
          controller: _controller,
          autofocus: true,
          enabled: !_saving,
          textCapitalization: TextCapitalization.characters,
          autocorrect: false,
          enableSuggestions: false,
          textInputAction: TextInputAction.done,
          inputFormatters: [
            FilteringTextInputFormatter.allow(RegExp(r'[A-Za-z0-9 \-]')),
            TextInputFormatter.withFunction(
              (_, next) => next.copyWith(text: next.text.toUpperCase()),
            ),
          ],
          onChanged: (_) => setState(() {
            _serverError = null;
            if (normalizeInviteCode(_controller.text).length >=
                kInviteCodeLength) {
              _touched = true;
            }
          }),
          onSubmitted: (_) => _submit(),
          decoration: InputDecoration(
            labelText: 'Invite code',
            hintText: 'e.g. NDLBAR2468',
            helperText:
                '$length/$kInviteCodeLength · letters and 2–9, '
                'no I, O, 0 or 1',
            errorText: _serverError ?? problem,
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _saving ? null : () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          key: const Key('create-invite'),
          onPressed: _saving ? null : _submit,
          child: Text(_saving ? 'Adding…' : 'Add code'),
        ),
      ],
    );
  }
}
