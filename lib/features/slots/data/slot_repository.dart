import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/supabase/supabase_providers.dart';
import '../domain/slot.dart';

part 'slot_repository.g.dart';

class SlotRepository {
  SlotRepository(this._client);

  final SupabaseClient _client;

  /// Creates today's slots if the daily job hasn't yet. Idempotent.
  Future<void> ensureToday() => _client.rpc<void>('ensure_today_slots');

  /// Every stall's slots from [start] on, live, so "3 left" and the load
  /// badges update as people book.
  Stream<List<Slot>> watchFrom(DateTime start) => _client
      .from('slots')
      .stream(primaryKey: ['id'])
      .gte('slot_time', start.toUtc().toIso8601String())
      .order('slot_time', ascending: true)
      .map((rows) => rows.map(Slot.fromJson).toList());
}

@Riverpod(keepAlive: true)
SlotRepository slotRepository(Ref ref) =>
    SlotRepository(ref.watch(supabaseClientProvider));
