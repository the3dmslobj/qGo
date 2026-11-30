import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_icons.dart';
import '../../../core/errors/app_exception.dart';
import '../../../core/theme/qgo_colors.dart';
import '../../../core/theme/tokens.dart';
import '../../../core/utils/validators.dart';
import '../../../core/widgets/cobalt_top.dart';
import '../../../core/widgets/state_views.dart';
import 'auth_controller.dart';

/// Student enters a stall invite code to become that stall's staff.
/// On success the profile stream updates and the router moves them to the
/// staff area automatically.
class JoinStaffScreen extends ConsumerStatefulWidget {
  const JoinStaffScreen({super.key});

  @override
  ConsumerState<JoinStaffScreen> createState() => _JoinStaffScreenState();
}

class _JoinStaffScreenState extends ConsumerState<JoinStaffScreen> {
  final _formKey = GlobalKey<FormState>();
  final _code = TextEditingController();

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;
    final joined = await ref
        .read(authControllerProvider.notifier)
        .joinStall(_code.text);
    // A light tap as the app switches to the staff board.
    if (joined) unawaited(HapticFeedback.lightImpact());
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(authControllerProvider);
    final busy = state.isLoading;
    final theme = Theme.of(context);
    final qgo = context.qgo;

    return CobaltTopScaffold(
      top: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Semantics(
            header: true,
            child: Text(
              'Join as stall staff',
              style: theme.textTheme.headlineLarge?.copyWith(
                color: qgo.onCobalt,
              ),
            ),
          ),
        ],
      ),
      slivers: [
        SliverSafeArea(
          top: false,
          sliver: SliverToBoxAdapter(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: kMaxContentWidth),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(
                    Gap.screen + Gap.xs,
                    0,
                    Gap.screen + Gap.xs,
                    Gap.xl,
                  ),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          'Your stall manager can give you a 10-character '
                          'invite code. Once you join, this account opens '
                          'the staff order board instead of the student app.',
                          style: theme.textTheme.bodyLarge?.copyWith(
                            color: qgo.mute,
                          ),
                        ),
                        const SizedBox(height: Gap.xl),
                        TextFormField(
                          controller: _code,
                          enabled: !busy,
                          autofocus: true,
                          autocorrect: false,
                          enableSuggestions: false,
                          textCapitalization: TextCapitalization.characters,
                          textInputAction: TextInputAction.done,
                          onFieldSubmitted: (_) => _submit(),
                          inputFormatters: [
                            FilteringTextInputFormatter.allow(
                              RegExp('[A-Za-z0-9]'),
                            ),
                            LengthLimitingTextInputFormatter(10),
                            _UpperCaseFormatter(),
                          ],
                          style: theme.textTheme.titleLarge?.copyWith(
                            letterSpacing: 4,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                          decoration: const InputDecoration(
                            labelText: 'Invite code',
                            // Error messages wrap instead of being cut off
                            // with large text.
                            errorMaxLines: 6,
                            hintText: 'ABCDE12345',
                            prefixIcon: Icon(PhosphorIconsRegular.key),
                          ),
                          validator: Validators.inviteCode,
                        ),
                        const SizedBox(height: Gap.lg),
                        if (state.hasError) ...[
                          ErrorBanner(message: friendlyError(state.error!)),
                          const SizedBox(height: Gap.lg),
                        ],
                        FilledButton(
                          onPressed: busy ? null : _submit,
                          style: FilledButton.styleFrom(
                            minimumSize: const Size.fromHeight(52),
                          ),
                          child: busy
                              ? const SizedBox.square(
                                  dimension: 22,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2.5,
                                    semanticsLabel: 'Joining stall',
                                  ),
                                )
                              : const Text('Join stall'),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _UpperCaseFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) => newValue.copyWith(text: newValue.text.toUpperCase());
}
