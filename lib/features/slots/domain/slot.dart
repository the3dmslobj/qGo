import 'package:freezed_annotation/freezed_annotation.dart';

import '../../../core/utils/json_converters.dart';

part 'slot.freezed.dart';
part 'slot.g.dart';

/// Row in `public.slots`: a 10-minute pickup window at one stall.
@freezed
abstract class Slot with _$Slot {
  const factory Slot({
    required String id,
    required String stallId,
    @LocalDateTimeConverter() required DateTime slotTime,
    required int capacity,
    @Default(0) int booked,
  }) = _Slot;

  const Slot._();

  factory Slot.fromJson(Map<String, dynamic> json) => _$SlotFromJson(json);

  /// Places still free (never negative).
  int get left => capacity - booked > 0 ? capacity - booked : 0;

  bool get isFull => left == 0;
}
