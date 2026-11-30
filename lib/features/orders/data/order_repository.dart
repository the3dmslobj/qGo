import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/supabase/supabase_providers.dart';
import '../../cart/domain/cart.dart';
import '../domain/order.dart';

part 'order_repository.g.dart';

class OrderRepository {
  OrderRepository(this._client);

  final SupabaseClient _client;

  /// Books the slot and creates the order in one database transaction.
  ///
  /// Only item ids and quantities are sent: the server prices the order from
  /// the menu. Sending the same [requestId] again returns the same order.
  Future<Order> placeOrder({
    required String stallId,
    required String slotId,
    required List<CartLine> lines,
    required String note,
    required String requestId,
  }) async {
    final row = await _client.rpc<Map<String, dynamic>>(
      'place_order',
      params: {
        'p_stall_id': stallId,
        'p_slot_id': slotId,
        'p_items': [
          for (final l in lines)
            {'menu_item_id': l.item.id, 'quantity': l.quantity},
        ],
        'p_note': note.trim().isEmpty ? null : note.trim(),
        'p_request_id': requestId,
      },
    );
    return Order.fromJson(row);
  }

  /// Cancels the student's own order while it's still "placed" and gives the
  /// slot place back (`cancel_order()`).
  Future<void> cancel(String orderId) =>
      _client.rpc<void>('cancel_order', params: {'p_order_id': orderId});

  /// One order, live: status, delay and ready time update as staff work.
  /// Emits null if it doesn't exist or isn't the student's.
  Stream<Order?> watch(String orderId) => _client
      .from('orders')
      .stream(primaryKey: ['id'])
      .eq('id', orderId)
      .map((rows) => rows.isEmpty ? null : Order.fromJson(rows.first));

  /// The student's recent orders, newest first, live.
  Stream<List<Order>> watchMine(String userId) => _client
      .from('orders')
      .stream(primaryKey: ['id'])
      .eq('user_id', userId)
      .order('created_at', ascending: false)
      .limit(50)
      .map((rows) => rows.map(Order.fromJson).toList());

  /// One order with its items and stall name. Students can only read their
  /// own orders (Row Level Security).
  Future<Order> fetch(String orderId) async {
    final row = await _client
        .from('orders')
        .select('*, order_items(*), stalls(name)')
        .eq('id', orderId)
        .single();
    return Order.fromJson(row);
  }
}

@Riverpod(keepAlive: true)
OrderRepository orderRepository(Ref ref) =>
    OrderRepository(ref.watch(supabaseClientProvider));
