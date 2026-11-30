import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../auth/presentation/auth_providers.dart';
import '../../orders/domain/order.dart';
import '../../stalls/domain/stall.dart';
import '../../stalls/presentation/stall_providers.dart';
import '../data/staff_repository.dart';
import '../domain/staff_invite.dart';

part 'staff_providers.g.dart';

/// The signed-in staff member's stall id, or null for students.
@riverpod
String? staffStallId(Ref ref) => ref.watch(
  currentProfileProvider.select(
    (p) => (p.value?.isStaff ?? false) ? p.value?.stallId : null,
  ),
);

/// The staff member's own stall, live (paused, prep time, capacity).
/// Rebuilds whenever the stalls stream emits.
@riverpod
Future<Stall?> myStall(Ref ref) async {
  final stallId = ref.watch(staffStallIdProvider);
  if (stallId == null) return null;
  final stalls = await ref.watch(stallsProvider.future);
  return stalls.where((s) => s.id == stallId).firstOrNull;
}

/// The stall's orders placed today, live. Staff only.
@riverpod
Stream<List<Order>> stallOrders(Ref ref) {
  final stallId = ref.watch(staffStallIdProvider);
  if (stallId == null) return Stream.value(const []);
  return ref.watch(staffRepositoryProvider).watchOrders(stallId).map((orders) {
    final now = DateTime.now();
    return orders
        .where(
          (o) =>
              o.slotTime.year == now.year &&
              o.slotTime.month == now.month &&
              o.slotTime.day == now.day,
        )
        .toList();
  });
}

/// One order from the live board, or null if it's gone.
@riverpod
Order? stallOrder(Ref ref, String orderId) => ref.watch(
  stallOrdersProvider.select(
    (orders) => orders.value?.where((o) => o.id == orderId).firstOrNull,
  ),
);

/// An order's items, fetched once and kept: they never change.
@Riverpod(keepAlive: true)
Future<List<OrderItem>> orderItems(Ref ref, String orderId) =>
    ref.watch(staffRepositoryProvider).fetchItems(orderId);

/// The stall's active invite codes. Refreshed by invalidating it after a
/// code is added or turned off.
@riverpod
Future<List<StaffInvite>> stallInvites(Ref ref) async {
  if (ref.watch(staffStallIdProvider) == null) return const [];
  return ref.watch(staffRepositoryProvider).listInvites();
}
