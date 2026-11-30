import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_icons.dart';
import '../../../core/errors/app_exception.dart';
import '../../../core/theme/tokens.dart';
import '../../../core/utils/validators.dart';
import '../../../core/widgets/state_views.dart';
import '../data/auth_repository.dart';
import 'auth_controller.dart';
import 'widgets/qgo_wordmark.dart';

enum _Mode { signIn, signUp }

class SignInScreen extends ConsumerStatefulWidget {
  const SignInScreen({super.key});

  @override
  ConsumerState<SignInScreen> createState() => _SignInScreenState();
}

class _SignInScreenState extends ConsumerState<SignInScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  _Mode _mode = _Mode.signIn;
  bool _obscure = true;

  /// Set after sign-up when Supabase requires email confirmation.
  String? _confirmationSentTo;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  AuthController get _auth => ref.read(authControllerProvider.notifier);

  Future<void> _submitEmail() async {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;
    if (_mode == _Mode.signIn) {
      await _auth.signInWithEmail(_email.text, _password.text);
      return; // Router navigates when the session appears.
    }
    final result = await _auth.signUpWithEmail(
      email: _email.text,
      password: _password.text,
      displayName: _name.text,
    );
    if (result == SignUpResult.needsEmailConfirmation && mounted) {
      setState(() => _confirmationSentTo = _email.text.trim());
    }
  }

  void _switchMode(_Mode mode) {
    _auth.clearError();
    setState(() {
      _mode = mode;
      _confirmationSentTo = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(authControllerProvider);
    final busy = state.isLoading;
    final theme = Theme.of(context);
    final isSignUp = _mode == _Mode.signUp;

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(Gap.screen),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: kMaxContentWidth),
              child: AutofillGroup(
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const SizedBox(height: Gap.xl),
                      Center(
                        child: Semantics(
                          header: true,
                          child: const QgoWordmark(size: 56),
                        ),
                      ),
                      const SizedBox(height: Gap.md),
                      Text(
                        'Order ahead. Know exactly when it’s ready.',
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodyLarge?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: Gap.xxl),
                      OutlinedButton.icon(
                        onPressed: busy ? null : _auth.signInWithGoogle,
                        icon: const Icon(
                          PhosphorIconsRegular.googleLogo,
                          size: 32,
                        ),
                        label: const Text('Continue with Google'),
                      ),
                      const SizedBox(height: Gap.xl),
                      const _OrDivider(),
                      const SizedBox(height: Gap.xl),
                      SegmentedButton<_Mode>(
                        segments: const [
                          ButtonSegment(
                            value: _Mode.signIn,
                            label: Text('Sign in'),
                          ),
                          ButtonSegment(
                            value: _Mode.signUp,
                            label: Text('Create account'),
                          ),
                        ],
                        selected: {_mode},
                        showSelectedIcon: false,
                        onSelectionChanged: busy
                            ? null
                            : (s) => _switchMode(s.first),
                      ),
                      const SizedBox(height: Gap.lg),
                      if (_confirmationSentTo != null) ...[
                        _ConfirmEmailNotice(email: _confirmationSentTo!),
                        const SizedBox(height: Gap.lg),
                      ],
                      if (isSignUp) ...[
                        TextFormField(
                          // Stable keys keep each field's error with it when
                          // the name field appears/disappears.
                          key: const ValueKey('name'),
                          controller: _name,
                          enabled: !busy,
                          textInputAction: TextInputAction.next,
                          textCapitalization: TextCapitalization.words,
                          autofillHints: const [AutofillHints.name],
                          decoration: const InputDecoration(
                            labelText: 'Your name',
                            // Error messages wrap instead of being cut off
                            // with large text.
                            errorMaxLines: 6,
                            prefixIcon: Icon(
                              PhosphorIconsRegular.identificationBadge,
                            ),
                          ),
                          validator: Validators.displayName,
                        ),
                        const SizedBox(height: Gap.md),
                      ],
                      TextFormField(
                        key: const ValueKey('email'),
                        controller: _email,
                        enabled: !busy,
                        keyboardType: TextInputType.emailAddress,
                        textInputAction: TextInputAction.next,
                        autocorrect: false,
                        autofillHints: const [AutofillHints.email],
                        decoration: const InputDecoration(
                          labelText: 'University email',
                          errorMaxLines: 6,
                          prefixIcon: Icon(PhosphorIconsRegular.at),
                        ),
                        validator: Validators.email,
                      ),
                      const SizedBox(height: Gap.md),
                      TextFormField(
                        key: const ValueKey('password'),
                        controller: _password,
                        enabled: !busy,
                        obscureText: _obscure,
                        textInputAction: TextInputAction.done,
                        autofillHints: [
                          isSignUp
                              ? AutofillHints.newPassword
                              : AutofillHints.password,
                        ],
                        onFieldSubmitted: (_) => _submitEmail(),
                        decoration: InputDecoration(
                          labelText: 'Password',
                          helperText: isSignUp ? 'At least 8 characters' : null,
                          helperMaxLines: 2,
                          errorMaxLines: 6,
                          prefixIcon: const Icon(PhosphorIconsRegular.lock),
                          suffixIcon: IconButton(
                            tooltip: _obscure
                                ? 'Show password'
                                : 'Hide password',
                            onPressed: () =>
                                setState(() => _obscure = !_obscure),
                            icon: Icon(
                              _obscure
                                  ? PhosphorIconsRegular.eye
                                  : PhosphorIconsRegular.eyeSlash,
                            ),
                          ),
                        ),
                        validator: Validators.password,
                      ),
                      const SizedBox(height: Gap.lg),
                      if (state.hasError) ...[
                        ErrorBanner(message: friendlyError(state.error!)),
                        const SizedBox(height: Gap.lg),
                      ],
                      FilledButton(
                        onPressed: busy ? null : _submitEmail,
                        child: busy
                            ? SizedBox.square(
                                dimension: 22,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2.5,
                                  semanticsLabel: isSignUp
                                      ? 'Creating account'
                                      : 'Signing in',
                                ),
                              )
                            : Text(isSignUp ? 'Create account' : 'Sign in'),
                      ),
                      const SizedBox(height: Gap.xl),
                      Text(
                        'Stall staff: sign in with your own account, then '
                        'enter your stall’s invite code in Profile.',
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _OrDivider extends StatelessWidget {
  const _OrDivider();

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.onSurfaceVariant;
    return Row(
      children: [
        const Expanded(child: Divider()),
        Flexible(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: Gap.md),
            child: Text(
              'or use email',
              textAlign: TextAlign.center,
              style: TextStyle(color: color),
            ),
          ),
        ),
        const Expanded(child: Divider()),
      ],
    );
  }
}

class _ConfirmEmailNotice extends StatelessWidget {
  const _ConfirmEmailNotice({required this.email});

  final String email;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Semantics(
      liveRegion: true,
      child: Container(
        padding: const EdgeInsets.all(Gap.md),
        decoration: BoxDecoration(
          color: scheme.primaryContainer,
          borderRadius: const BorderRadius.all(Radius.circular(Radii.md)),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              PhosphorIconsRegular.envelopeOpen,
              color: scheme.onPrimaryContainer,
            ),
            const SizedBox(width: Gap.md),
            Expanded(
              child: Text(
                'Check $email for a confirmation link, then come back and sign in.',
                style: TextStyle(color: scheme.onPrimaryContainer),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
