import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/errors/app_exception.dart';

/// Turns a failed staff action (status change, delay, settings) into a
/// short sentence. The SQL functions raise stable codes.
String staffErrorMessage(Object error) {
  if (error is PostgrestException) {
    final message = switch (error.message) {
      'invalid_transition' =>
        'This order was already updated. The board shows the latest.',
      'order_not_found' => 'This order isn’t on your board any more.',
      'reason_required' => 'Choose a reason before cancelling.',
      'cannot_delay' => 'Only orders still being made can be delayed.',
      'delay_too_long' => 'That would delay the order by more than 2 hours.',
      'invalid_delay' => 'Delays are 5, 10 or 15 minutes.',
      'not_staff' => 'Only stall staff can do this.',
      _ => null,
    };
    if (message != null) return message;
  }
  return friendlyError(error);
}
