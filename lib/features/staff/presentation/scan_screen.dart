import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/theme/app_icons.dart';
import '../../../core/theme/qgo_colors.dart';
import '../../../core/theme/status_colors.dart';
import '../../../core/theme/tokens.dart';
import '../../../core/widgets/text_scale.dart';
import '../../orders/domain/order.dart';
import '../data/staff_repository.dart';
import '../domain/staff_errors.dart';

/// The same scanned code is ignored for this long after it was handled, so
/// a QR code still in front of the camera isn't sent twice.
const kRescanCooldown = Duration(seconds: 3);

/// A successful hand-over clears itself after this long so the next
/// student can scan straight away. Failures stay until staff tap.
const kScanSuccessReset = Duration(seconds: 4);

/// Longest order number staff can type ("A042").
const kMaxOrderNoLength = 6;

/// Builds the camera preview. It calls `onCode` with each QR code it reads
/// and `onError` once when the camera can't start (permission or hardware).
typedef ScannerBuilder = Widget Function(
  BuildContext context,
  ValueChanged<String> onCode,
  void Function(Object error) onError,
);

/// Scan to hand over: the camera reads the student's QR code and marks the
/// order collected. Typing the order number works without the camera.
class StaffScanScreen extends ConsumerStatefulWidget {
  const StaffScanScreen({super.key, this.scannerBuilder});

  /// Replaces the real camera, for tests.
  @visibleForTesting
  final ScannerBuilder? scannerBuilder;

  @override
  ConsumerState<StaffScanScreen> createState() => _StaffScanScreenState();
}

class _StaffScanScreenState extends ConsumerState<StaffScanScreen> {
  final _orderNo = TextEditingController();
  final _orderNoFocus = FocusNode();

  /// A collect request is running.
  bool _working = false;

  /// The last hand-over result, shown until staff move on.
  _Outcome? _outcome;

  /// Set once the camera fails; the typed fallback takes over.
  Object? _cameraError;

  /// The code handled most recently, ignored until [_cooldown] ends.
  String? _recentCode;
  Timer? _cooldown;
  Timer? _autoReset;

  @override
  void dispose() {
    _cooldown?.cancel();
    _autoReset?.cancel();
    _orderNo.dispose();
    _orderNoFocus.dispose();
    super.dispose();
  }

  bool get _cameraOff => _cameraError != null;

  void _onCode(String raw) {
    final code = raw.trim();
    if (!mounted || code.isEmpty || _working || _outcome != null) return;
    if (code == _recentCode) return;
    _recentCode = code;
    _cooldown?.cancel();
    _cooldown = Timer(kRescanCooldown, () => _recentCode = null);
    unawaited(_handover(qrToken: code));
  }

  void _onCameraError(Object error) {
    if (!mounted || _cameraOff) return;
    setState(() => _cameraError = error);
    if (_outcome == null) _orderNoFocus.requestFocus();
  }

  Future<void> _submitTyped() async {
    final text = _orderNo.text.trim().toUpperCase();
    if (text.isEmpty || _working) return;
    _orderNoFocus.unfocus();
    await _handover(orderNo: text);
  }

  Future<void> _handover({String? qrToken, String? orderNo}) async {
    _autoReset?.cancel();
    setState(() {
      _working = true;
      _outcome = null;
    });
    try {
      final order = await ref
          .read(staffRepositoryProvider)
          .collect(qrToken: qrToken, orderNo: orderNo);
      if (!mounted) return;
      unawaited(HapticFeedback.mediumImpact());
      if (orderNo != null) _orderNo.clear();
      setState(() {
        _working = false;
        _outcome = _Outcome.success(order);
      });
      if (!_cameraOff) _autoReset = Timer(kScanSuccessReset, _reset);
    } catch (e) {
      if (!mounted) return;
      unawaited(HapticFeedback.heavyImpact());
      setState(() {
        _working = false;
        _outcome = _Outcome.failure(e);
      });
    }
  }

  /// Back to scanning (or typing, when the camera is off).
  void _reset() {
    _autoReset?.cancel();
    if (!mounted) return;
    setState(() => _outcome = null);
    if (_cameraOff) _orderNoFocus.requestFocus();
  }

  Widget _scanner(BuildContext context) {
    final builder = widget.scannerBuilder;
    if (builder != null) return builder(context, _onCode, _onCameraError);
    return _CameraScanner(
      paused: _outcome != null || _working,
      onCode: _onCode,
      onError: _onCameraError,
    );
  }

  @override
  Widget build(BuildContext context) {
    final outcome = _outcome;
    final String actionLabel;
    if (outcome == null) {
      actionLabel = '';
    } else if (_cameraOff) {
      actionLabel = outcome.success ? 'Next order' : 'Try again';
    } else {
      actionLabel = outcome.success ? 'Scan next' : 'Scan again';
    }

    return Scaffold(
      appBar: AppBar(
        leading: ModalRoute.of(context)?.impliesAppBarDismissal ?? false
            ? IconButton(
                tooltip: 'Back',
                onPressed: () => Navigator.maybePop(context),
                icon: const Icon(PhosphorIconsRegular.arrowLeft),
              )
            : null,
        title: const Text('Scan to hand over'),
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: kMaxContentWidth),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(
                      Gap.screen,
                      Gap.md,
                      Gap.screen,
                      0,
                    ),
                    child: ClipRRect(
                      borderRadius: const BorderRadius.all(
                        Radius.circular(Radii.xl),
                      ),
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          if (_cameraOff)
                            _CameraOff(error: _cameraError!)
                          else ...[
                            ExcludeSemantics(child: _scanner(context)),
                            const _ScanFrame(),
                          ],
                          if (_working)
                            const ColoredBox(
                              color: Color(0x99000000),
                              child: Center(
                                child: CircularProgressIndicator(
                                  semanticsLabel: 'Checking the order',
                                ),
                              ),
                            ),
                          if (outcome != null)
                            _ResultPanel(
                              outcome: outcome,
                              actionLabel: actionLabel,
                              onAction: _reset,
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
                _TypedHandover(
                  controller: _orderNo,
                  focusNode: _orderNoFocus,
                  working: _working,
                  onSubmit: _submitTyped,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// What happened to the last scan or typed number.
class _Outcome {
  _Outcome.success(Order order)
    : success = true,
      tone = StatusTone.success,
      title = 'Collected ${order.displayNumber}',
      detail = _nonEmpty(order.customerName);

  _Outcome.failure(Object error)
    : success = false,
      tone = _isNotReady(error) ? StatusTone.warning : StatusTone.danger,
      title = handoverErrorMessage(error),
      detail = null;

  final bool success;
  final StatusTone tone;
  final String title;
  final String? detail;

  IconData get icon => switch (tone) {
    StatusTone.success => PhosphorIconsRegular.checkCircle,
    StatusTone.warning => PhosphorIconsRegular.hourglassHigh,
    _ => PhosphorIconsRegular.warningCircle,
  };

  static bool _isNotReady(Object error) =>
      error is PostgrestException && error.message == 'not_ready';

  static String? _nonEmpty(String? text) {
    final trimmed = text?.trim() ?? '';
    return trimmed.isEmpty ? null : trimmed;
  }
}

/// The big result over the camera area: a soft green, amber or red panel
/// with the outcome in serif, announced to screen readers.
class _ResultPanel extends StatelessWidget {
  const _ResultPanel({
    required this.outcome,
    required this.actionLabel,
    required this.onAction,
  });

  final _Outcome outcome;
  final String actionLabel;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.tone(outcome.tone);
    final detail = outcome.detail;

    return Material(
      key: const Key('scan-result'),
      color: colors.container,
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(Gap.xl),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Semantics(
                container: true,
                liveRegion: true,
                label: detail == null
                    ? outcome.title
                    : '${outcome.title}. $detail',
                excludeSemantics: true,
                child: Column(
                  children: [
                    Container(
                      width: 88,
                      height: 88,
                      decoration: BoxDecoration(
                        color: theme.colorScheme.surface,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(outcome.icon, size: 48, color: colors.base),
                    ),
                    const SizedBox(height: Gap.lg),
                    Text(
                      outcome.title,
                      textAlign: TextAlign.center,
                      style: theme.textTheme.headlineLarge?.copyWith(
                        color: colors.onContainer,
                      ),
                    ),
                    if (detail != null) ...[
                      const SizedBox(height: Gap.xs),
                      Text(
                        detail,
                        textAlign: TextAlign.center,
                        style: theme.textTheme.titleLarge?.copyWith(
                          color: colors.onContainer,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: Gap.xl),
              FilledButton.icon(
                key: const Key('scan-result-action'),
                onPressed: onAction,
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(TapTarget.staff),
                  textStyle: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                icon: const Icon(PhosphorIconsRegular.scan),
                label: Text(actionLabel),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A square frame and a hint over the camera preview.
class _ScanFrame extends StatelessWidget {
  const _ScanFrame();

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: LayoutBuilder(
        builder: (context, constraints) {
          final side = constraints.biggest.shortestSide * 0.65;
          return Stack(
            children: [
              Center(
                child: Container(
                  width: side,
                  height: side,
                  decoration: BoxDecoration(
                    borderRadius: Radii.card,
                    border: Border.all(color: Colors.white, width: 3),
                  ),
                ),
              ),
              Positioned(
                left: Gap.md,
                right: Gap.md,
                bottom: Gap.md,
                child: Center(
                  child: DecoratedBox(
                    decoration: const BoxDecoration(
                      color: Color(0xB3000000),
                      borderRadius: Radii.chip,
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: Gap.md,
                        vertical: Gap.sm,
                      ),
                      child: Text(
                        'Point at the student’s QR code',
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.titleSmall
                            ?.copyWith(color: Colors.white),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

/// Takes the camera's place when it can't be used.
class _CameraOff extends StatelessWidget {
  const _CameraOff({required this.error});

  final Object error;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final denied = switch (error) {
      MobileScannerException(
        errorCode: MobileScannerErrorCode.permissionDenied,
      ) =>
        true,
      _ => false,
    };
    final qgo = context.qgo;
    return ColoredBox(
      color: qgo.surfaceSoft,
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(Gap.xl),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ExcludeSemantics(
                child: Container(
                  width: 72,
                  height: 72,
                  decoration: BoxDecoration(
                    color: qgo.cobaltSoft,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    denied
                        ? PhosphorIconsRegular.cameraSlash
                        : PhosphorIconsRegular.videoCameraSlash,
                    size: 36,
                    color: qgo.onCobaltSoft,
                  ),
                ),
              ),
              const SizedBox(height: Gap.lg),
              Text(
                denied
                    ? 'Camera access is off. Type the order number instead.'
                    : 'The camera isn’t working. Type the order number instead.',
                textAlign: TextAlign.center,
                style: theme.textTheme.titleMedium?.copyWith(
                  color: scheme.onSurface,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// "Order number" + "Hand over": always there, for when scanning won't do.
class _TypedHandover extends StatelessWidget {
  const _TypedHandover({
    required this.controller,
    required this.focusNode,
    required this.working,
    required this.onSubmit,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final bool working;
  final VoidCallback onSubmit;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.all(Gap.screen),
      child: ValueListenableBuilder<TextEditingValue>(
        valueListenable: controller,
        builder: (context, value, _) {
          final canSubmit = !working && value.text.trim().isNotEmpty;
          final field = TextField(
            key: const Key('order-no-field'),
            controller: controller,
            focusNode: focusNode,
            autocorrect: false,
            enableSuggestions: false,
            textCapitalization: TextCapitalization.characters,
            textInputAction: TextInputAction.done,
            onSubmitted: (_) => onSubmit(),
            inputFormatters: [
              FilteringTextInputFormatter.allow(RegExp('[A-Za-z0-9]')),
              LengthLimitingTextInputFormatter(kMaxOrderNoLength),
              _UpperCaseFormatter(),
            ],
            style: theme.textTheme.titleLarge?.copyWith(
              letterSpacing: 2,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
            decoration: const InputDecoration(
              labelText: 'Order number',
              hintText: 'e.g. A042',
              prefixText: '#',
            ),
          );
          final qgo = context.qgo;
          final button = FilledButton(
            key: const Key('typed-hand-over'),
            onPressed: canSubmit ? onSubmit : null,
            // "Hand over" is a final commit: ink, as on the board.
            style: FilledButton.styleFrom(
              backgroundColor: qgo.ink,
              foregroundColor: qgo.onInk,
              minimumSize: const Size(0, TapTarget.staff),
              padding: const EdgeInsets.symmetric(horizontal: Gap.xl),
              textStyle: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
            child: const Text('Hand over'),
          );
          return LayoutBuilder(
            builder: (context, constraints) {
              // With large text the button goes under the field, so the
              // field stays wide enough to show the whole number.
              if (context.isCramped(constraints.maxWidth, 300)) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    field,
                    const SizedBox(height: Gap.md),
                    button,
                  ],
                );
              }
              return Row(
                children: [
                  Expanded(child: field),
                  const SizedBox(width: Gap.md),
                  button,
                ],
              );
            },
          );
        },
      ),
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

/// The real camera: QR codes only, each code reported once in a row.
/// Pauses while [paused] (a result is showing) and with the app in the
/// background; releases the camera when it leaves the screen.
class _CameraScanner extends StatefulWidget {
  const _CameraScanner({
    required this.paused,
    required this.onCode,
    required this.onError,
  });

  final bool paused;
  final ValueChanged<String> onCode;
  final void Function(Object error) onError;

  @override
  State<_CameraScanner> createState() => _CameraScannerState();
}

class _CameraScannerState extends State<_CameraScanner>
    with WidgetsBindingObserver {
  final _controller = MobileScannerController(
    detectionSpeed: DetectionSpeed.noDuplicates,
    formats: const [BarcodeFormat.qrCode],
  );
  bool _reported = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _controller.addListener(_onState);
  }

  @override
  void didUpdateWidget(_CameraScanner oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.paused == widget.paused) return;
    if (widget.paused) {
      unawaited(_controller.pause());
    } else {
      unawaited(_start());
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (!_controller.value.hasCameraPermission) return;
    switch (state) {
      case AppLifecycleState.resumed:
        if (!widget.paused) unawaited(_start());
      case AppLifecycleState.inactive:
        unawaited(_controller.stop());
      case AppLifecycleState.detached:
      case AppLifecycleState.hidden:
      case AppLifecycleState.paused:
        break;
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _controller.removeListener(_onState);
    unawaited(_controller.dispose());
    super.dispose();
  }

  Future<void> _start() async {
    try {
      await _controller.start();
    } on MobileScannerException catch (e) {
      // Still starting, or already running: nothing to do.
      if (e.errorCode != MobileScannerErrorCode.controllerInitializing &&
          e.errorCode != MobileScannerErrorCode.controllerAlreadyInitialized) {
        _report(e);
      }
    }
  }

  void _onState() {
    final error = _controller.value.error;
    if (error != null) _report(error);
  }

  void _report(Object error) {
    if (_reported || !mounted) return;
    _reported = true;
    widget.onError(error);
  }

  void _onDetect(BarcodeCapture capture) {
    for (final barcode in capture.barcodes) {
      final value = barcode.rawValue;
      if (value != null && value.isNotEmpty) {
        widget.onCode(value);
        return;
      }
    }
  }

  @override
  Widget build(BuildContext context) => MobileScanner(
    controller: _controller,
    onDetect: _onDetect,
    errorBuilder: (context, error) => const ColoredBox(color: Colors.black),
  );
}
