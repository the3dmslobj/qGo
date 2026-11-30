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
      'not_late_yet' =>
        'You can mark a no-show 15 minutes after the order was ready.',
      'invalid_invite_format' =>
        'Codes are 10 letters and digits 2–9, without I, O, 0 or 1.',
      'invite_taken' => 'That code is already used. Try another one.',
      'too_many_invites' =>
        'Your stall has 20 active codes. Turn one off to add another.',
      'invite_not_found' => 'That code was already turned off.',
      _ => null,
    };
    if (message != null) return message;
  }
  return friendlyError(error);
}

/// The outcome line after a scan or a typed order number fails, e.g.
/// "#A042 isn’t ready yet." The SQL function puts the order number in
/// `details` where it helps.
String handoverErrorMessage(Object error) {
  if (error is PostgrestException) {
    final no = error.details?.toString().trim();
    final order = no == null || no.isEmpty ? 'This order' : '#$no';
    final message = switch (error.message) {
      'order_not_found' => 'No order matches this code.',
      'invalid_code' => 'Scan a QR code or type an order number.',
      'other_stall' => 'This order is for another stall.',
      'already_collected' => '$order was already collected.',
      'not_ready' => '$order isn’t ready yet.',
      'order_cancelled' => '$order was cancelled.',
      'order_no_show' => '$order was marked as not collected.',
      _ => null,
    };
    if (message != null) return message;
  }
  return staffErrorMessage(error);
}
