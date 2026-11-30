# Screenshots

Real qGo screens rendered with fake data by
[`tool/screenshots/screenshots_test.dart`](../../tool/screenshots/screenshots_test.dart).
Phone shots are 1080 × 2340 px (360 × 780 dp at 3x); the tablet board is
2560 × 1600 px (1280 × 800 dp at 2x).

| Screen | Light | Dark |
| --- | --- | --- |
| Stalls home: load badges and earliest pickup | [1_stalls_light.png](1_stalls_light.png) | [1_stalls_dark.png](1_stalls_dark.png) |
| Stall menu: sold-out item and sticky cart bar | [2_stall_menu_light.png](2_stall_menu_light.png) | [2_stall_menu_dark.png](2_stall_menu_dark.png) |
| Cart: pickup slot selected, "Place order" | [3_cart_light.png](3_cart_light.png) | [3_cart_dark.png](3_cart_dark.png) |
| Live order tracker: preparing, pickup QR code | [4_order_tracker_light.png](4_order_tracker_light.png) | [4_order_tracker_dark.png](4_order_tracker_dark.png) |
| Staff order board (phone) | [5_staff_board_light.png](5_staff_board_light.png) | [5_staff_board_dark.png](5_staff_board_dark.png) |
| Staff order board (tablet, three columns) | [6_staff_board_tablet_light.png](6_staff_board_tablet_light.png) | [6_staff_board_tablet_dark.png](6_staff_board_tablet_dark.png) |

## Regenerate

```sh
flutter test tool/screenshots
```

This is separate from the normal `flutter test` run, which only scans
`test/`. The generator:

- loads Roboto and Material Icons from the Flutter SDK cache
  (`bin/cache/artifacts/material_fonts`; run `flutter precache` if it's
  missing) so text isn't drawn with the test font;
- uses Helvetica (macOS) or Noto Sans Thai (Linux, if installed) as a fallback
  for the "฿" sign, which Roboto doesn't have;
- overrides every Supabase-backed provider with fake stalls, slots, menu items
  and orders, at a fixed clock (1 Dec 2026, 12:31).

## App icon and splash

The icon and splash PNGs in `assets/icon/` are drawn the same way:

```sh
flutter test tool/icon                  # assets/icon/*.png
dart run flutter_launcher_icons         # Android mipmaps, iOS AppIcon set
dart run flutter_native_splash:create   # Android/iOS launch screens
```
