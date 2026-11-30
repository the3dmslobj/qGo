import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/errors/app_exception.dart';

const _slotCodes = {'slot_full', 'slot_too_soon', 'slot_not_found'};

/// Codes from `place_order()` whose fix is picking another time.
bool isSlotProblem(Object error) =>
    error is PostgrestException && _slotCodes.contains(error.message);

/// Turns a failed `place_order()` call into a sentence for the student.
///
/// The SQL function raises stable codes; `item_sold_out` carries the dish
/// name in `details`.
String placeOrderErrorMessage(Object error, {required String stallName}) {
  if (error is PostgrestException) {
    final message = switch (error.message) {
      'slot_full' => 'That slot just filled up. Pick another time.',
      'slot_too_soon' => 'That pickup time is too soon now. Pick a later one.',
      'slot_not_found' =>
        'That pickup time isn’t available any more. Pick another one.',
      'stall_paused' => '$stallName has paused orders.',
      'stall_closed' => '$stallName is closed now.',
      'stall_not_found' => 'This stall isn’t taking orders any more.',
      'item_sold_out' =>
        '${_dish(error.details)} sold out while you were ordering.',
      'item_unavailable' =>
        'Something in your cart is no longer on the menu. '
            'Check your cart and try again.',
      'invalid_order' =>
        'Something in your cart isn’t right. Check it and try again.',
      'note_too_long' => 'Keep the note under 120 characters.',
      _ => null,
    };
    if (message != null) return message;
  }
  return friendlyError(error);
}

String _dish(Object? details) {
  final name = details?.toString().trim() ?? '';
  return name.isEmpty ? 'An item' : name;
}

/// Why a student's cancel didn't go through.
String cancelOrderErrorMessage(Object error) {
  if (error is PostgrestException) {
    final message = switch (error.message) {
      'cannot_cancel' =>
        'The stall has already started on this order, so it can’t be '
            'cancelled here. Please ask at the counter.',
      'order_not_found' => 'We couldn’t find this order.',
      _ => null,
    };
    if (message != null) return message;
  }
  return friendlyError(error);
}
