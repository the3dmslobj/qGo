import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/supabase/supabase_providers.dart';
import '../domain/stall.dart';

part 'stall_repository.g.dart';

class StallRepository {
  StallRepository(this._client);

  final SupabaseClient _client;

  /// Every stall, live: a staff member pausing orders shows up immediately.
  Stream<List<Stall>> watchAll() => _client
      .from('stalls')
      .stream(primaryKey: ['id'])
      .order('sort_order', ascending: true)
      .map((rows) => rows.map(Stall.fromJson).toList());
}

@Riverpod(keepAlive: true)
StallRepository stallRepository(Ref ref) =>
    StallRepository(ref.watch(supabaseClientProvider));
