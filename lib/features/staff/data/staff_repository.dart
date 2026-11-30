import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/errors/app_exception.dart';
import '../../../core/supabase/supabase_providers.dart';
import '../../orders/domain/order.dart';
import '../../orders/domain/order_status.dart';
import '../domain/staff_invite.dart';

part 'staff_repository.g.dart';

/// Everything the staff screens read and write. Row Level Security limits
/// all of it to the signed-in staff member's own stall.
class StaffRepository {
  StaffRepository(this._client);

  final SupabaseClient _client;

  /// The stall's orders, live. Newest first from the server; the board sorts.
  Stream<List<Order>> watchOrders(String stallId) => _client
      .from('orders')
      .stream(primaryKey: ['id'])
      .eq('stall_id', stallId)
      .order('created_at', ascending: false)
      .limit(300)
      .map((rows) => rows.map(Order.fromJson).toList());

  /// An order's items. They never change after the order is placed.
  Future<List<OrderItem>> fetchItems(String orderId) async {
    final rows = await _client
        .from('order_items')
        .select()
        .eq('order_id', orderId);
    return rows.map(OrderItem.fromJson).toList();
  }

  /// One step along the status flow, checked by `set_order_status()`.
  Future<void> setStatus(
    String orderId,
    OrderStatus status, {
    String? reason,
  }) => _client.rpc<void>(
    'set_order_status',
    params: {
      'p_order_id': orderId,
      'p_status': _statusValue(status),
      'p_reason': reason,
    },
  );

  /// Hands over a ready order: by its scanned [qrToken], or by its typed
  /// [orderNo] (e.g. "A042" or "#a042") when the camera isn't available.
  /// Checked by `collect_order()`; returns the collected order.
  Future<Order> collect({String? qrToken, String? orderNo}) async {
    final row = await _client.rpc<Map<String, dynamic>>(
      'collect_order',
      params: {'p_qr_token': qrToken, 'p_order_no': orderNo},
    );
    return Order.fromJson(row);
  }

  /// Pushes the ready time back by 5, 10 or 15 minutes.
  Future<void> delay(String orderId, int minutes) => _client.rpc<void>(
    'delay_order',
    params: {'p_order_id': orderId, 'p_minutes': minutes},
  );

  /// Marks a dish sold out (or back in stock) for students straight away.
  Future<void> setItemAvailable(
    String itemId, {
    required bool available,
  }) async {
    final rows = await _client
        .from('menu_items')
        .update({'available': available})
        .eq('id', itemId)
        .select('id');
    _ensureUpdated(rows);
  }

  /// Changes the stall's own settings. Only these three columns are writable.
  Future<void> updateStall(
    String stallId, {
    bool? paused,
    int? prepMinutes,
    int? slotCapacity,
  }) async {
    final rows = await _client
        .from('stalls')
        .update({
          'paused': ?paused,
          'prep_minutes': ?prepMinutes,
          'slot_capacity': ?slotCapacity,
        })
        .eq('id', stallId)
        .select('id');
    _ensureUpdated(rows);
  }

  /// The stall's active invite codes, newest first (`list_stall_invites()`).
  Future<List<StaffInvite>> listInvites() async {
    final rows = await _client.rpc<List<dynamic>>('list_stall_invites');
    return rows.cast<Map<String, dynamic>>().map(StaffInvite.fromJson).toList();
  }

  /// Adds an invite code for the stall: [code] if given (checked by the
  /// database), otherwise a random one. Returns the stored code.
  Future<String> createInvite({String? code}) =>
      _client.rpc<String>('create_stall_invite', params: {'p_code': code});

  /// Turns an invite code off. People who already joined stay staff.
  Future<void> revokeInvite(String code) =>
      _client.rpc<void>('revoke_stall_invite', params: {'p_code': code});
}

/// Row Level Security turns a forbidden update into "0 rows changed"
/// rather than an error; surface that instead of pretending it saved.
void _ensureUpdated(List<Map<String, dynamic>> rows) {
  if (rows.isEmpty) {
    throw const AppException(
      'That change wasn’t saved. You can only edit your own stall.',
      code: 'not_saved',
    );
  }
}

String _statusValue(OrderStatus status) =>
    status == OrderStatus.noShow ? 'no_show' : status.name;

@Riverpod(keepAlive: true)
StaffRepository staffRepository(Ref ref) =>
    StaffRepository(ref.watch(supabaseClientProvider));
