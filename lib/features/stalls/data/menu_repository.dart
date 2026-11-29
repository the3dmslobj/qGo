import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/supabase/supabase_providers.dart';
import '../domain/menu_item.dart';

part 'menu_repository.g.dart';

class MenuRepository {
  MenuRepository(this._client);

  final SupabaseClient _client;

  /// A stall's menu, live: "Sold out" appears the moment staff flip it.
  Stream<List<MenuItem>> watchStall(String stallId) => _client
      .from('menu_items')
      .stream(primaryKey: ['id'])
      .eq('stall_id', stallId)
      .order('sort_order', ascending: true)
      .map((rows) => rows.map(MenuItem.fromJson).toList());
}

@Riverpod(keepAlive: true)
MenuRepository menuRepository(Ref ref) =>
    MenuRepository(ref.watch(supabaseClientProvider));
