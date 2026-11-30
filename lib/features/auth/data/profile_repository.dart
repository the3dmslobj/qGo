import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/supabase/supabase_providers.dart';
import '../../../core/utils/validators.dart';
import '../domain/profile.dart';

part 'profile_repository.g.dart';

class ProfileRepository {
  ProfileRepository(this._client);

  final SupabaseClient _client;

  /// Live profile row. Emits `null` if the row doesn't exist (yet).
  Stream<Profile?> watch(String uid) => _client
      .from('profiles')
      .stream(primaryKey: ['id'])
      .eq('id', uid)
      .map((rows) => rows.isEmpty ? null : Profile.fromJson(rows.first));

  /// Turns the signed-in user into staff of the stall the code belongs to.
  /// Validated entirely server-side by the `join_stall` SQL function.
  Future<void> joinStall(String code) => _client.rpc<void>(
    'join_stall',
    params: {'p_code': Validators.normalizeInviteCode(code)},
  );

  Future<void> updateDisplayName(String uid, String name) => _client
      .from('profiles')
      .update({'display_name': name.trim()})
      .eq('id', uid);

  /// Saves (or with null, clears) this device's push token. Only
  /// `display_name` and `fcm_token` are writable by the user.
  Future<void> updateFcmToken(String uid, String? token) =>
      _client.from('profiles').update({'fcm_token': token}).eq('id', uid);

  Future<String?> stallName(String stallId) async {
    final row = await _client
        .from('stalls')
        .select('name')
        .eq('id', stallId)
        .maybeSingle();
    return row?['name'] as String?;
  }
}

@Riverpod(keepAlive: true)
ProfileRepository profileRepository(Ref ref) =>
    ProfileRepository(ref.watch(supabaseClientProvider));
