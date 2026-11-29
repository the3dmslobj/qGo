import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'clock.g.dart';

/// The current time, re-emitted every 30 seconds so "Earliest pickup" and
/// open/closed states stay fresh while a screen is open.
///
/// Override in tests with a fixed `Stream.value(...)`.
@riverpod
Stream<DateTime> clock(Ref ref) async* {
  yield DateTime.now();
  yield* Stream.periodic(const Duration(seconds: 30), (_) => DateTime.now());
}
