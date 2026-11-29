import 'package:freezed_annotation/freezed_annotation.dart';

import '../../../core/utils/clock_time.dart';

part 'stall.freezed.dart';
part 'stall.g.dart';

/// Row in `public.stalls`. Staff change `paused`, `prep_minutes` and
/// `slot_capacity` from Phase 4; everything else is set in the dashboard.
@freezed
abstract class Stall with _$Stall {
  const factory Stall({
    required String id,
    required String name,
    String? description,
    @ClockTimeConverter() required ClockTime openFrom,
    @ClockTimeConverter() required ClockTime openUntil,
    @Default(false) bool paused,
    @Default(10) int prepMinutes,
    @Default(8) int slotCapacity,
    @Default(0) int sortOrder,
  }) = _Stall;

  factory Stall.fromJson(Map<String, dynamic> json) => _$StallFromJson(json);
}
