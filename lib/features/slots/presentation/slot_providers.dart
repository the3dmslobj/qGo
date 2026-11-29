import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../data/slot_repository.dart';
import '../domain/slot.dart';

part 'slot_providers.g.dart';

/// Today's slots for every stall, live.
@riverpod
Stream<List<Slot>> todaySlots(Ref ref) async* {
  final repo = ref.watch(slotRepositoryProvider);
  final now = DateTime.now();
  try {
    await repo.ensureToday();
  } on Object {
    // Usually the daily job already made them. If we're offline, the stream
    // below reports that error instead.
  }
  yield* repo.watchFrom(DateTime(now.year, now.month, now.day));
}
