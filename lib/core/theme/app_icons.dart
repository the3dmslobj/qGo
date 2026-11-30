import 'package:material_ui/material_ui.dart';

// Phosphor icons (https://phosphoricons.com, MIT licence, see
// assets/fonts/PHOSPHOR_LICENSE.txt), bundled as fonts in assets/fonts.
//
// Only the icons qGo uses are listed. To add one, find its codepoint in the
// phosphor_flutter package's phosphor_icons_<style>.dart (or the Phosphor
// font) and add a constant below. The package itself doesn't build on
// Flutter 3.50 (it subclasses IconData), so the fonts are used directly.

/// Phosphor icons, regular weight.
abstract final class PhosphorIconsRegular {
  static const user = IconData(0xe4c2, fontFamily: 'PhosphorRegular');
  static const arrowLeft = IconData(0xe058, fontFamily: 'PhosphorRegular');
  static const qrCode = IconData(0xe3e6, fontFamily: 'PhosphorRegular');
  static const arrowRight = IconData(0xe06c, fontFamily: 'PhosphorRegular');
  static const bowlFood = IconData(0xeaa4, fontFamily: 'PhosphorRegular');
  static const coffee = IconData(0xe1c2, fontFamily: 'PhosphorRegular');
  static const hamburger = IconData(0xe790, fontFamily: 'PhosphorRegular');
  static const cookie = IconData(0xe6ca, fontFamily: 'PhosphorRegular');
  static const pizza = IconData(0xe796, fontFamily: 'PhosphorRegular');
  static const cake = IconData(0xe780, fontFamily: 'PhosphorRegular');
  static const sparkle = IconData(0xe6a2, fontFamily: 'PhosphorRegular');
  static const bag = IconData(0xe0b0, fontFamily: 'PhosphorRegular');
  static const hand = IconData(0xe298, fontFamily: 'PhosphorRegular');
  static const arrowUpRight = IconData(0xe092, fontFamily: 'PhosphorRegular');
  static const alarm = IconData(0xe006, fontFamily: 'PhosphorRegular');
  static const arrowClockwise = IconData(0xe036, fontFamily: 'PhosphorRegular');
  static const arrowCounterClockwise = IconData(
    0xe038,
    fontFamily: 'PhosphorRegular',
  );
  static const at = IconData(0xe0ac, fontFamily: 'PhosphorRegular');
  static const batteryHigh = IconData(0xe0c2, fontFamily: 'PhosphorRegular');
  static const bellRinging = IconData(0xe5e8, fontFamily: 'PhosphorRegular');
  static const calendar = IconData(0xe108, fontFamily: 'PhosphorRegular');
  static const calendarX = IconData(0xe10c, fontFamily: 'PhosphorRegular');
  static const cameraSlash = IconData(0xe110, fontFamily: 'PhosphorRegular');
  static const caretRight = IconData(0xe13a, fontFamily: 'PhosphorRegular');
  static const cellSignalFull = IconData(0xe142, fontFamily: 'PhosphorRegular');
  static const check = IconData(0xe182, fontFamily: 'PhosphorRegular');
  static const checkCircle = IconData(0xe184, fontFamily: 'PhosphorRegular');
  static const copy = IconData(0xe1ca, fontFamily: 'PhosphorRegular');
  static const checks = IconData(0xe53a, fontFamily: 'PhosphorRegular');
  static const circleHalf = IconData(0xe18c, fontFamily: 'PhosphorRegular');
  static const clock = IconData(0xe19a, fontFamily: 'PhosphorRegular');
  static const clockClockwise = IconData(0xe19e, fontFamily: 'PhosphorRegular');
  static const cloudSlash = IconData(0xe1b6, fontFamily: 'PhosphorRegular');
  static const cloudWarning = IconData(0xea98, fontFamily: 'PhosphorRegular');
  static const cookingPot = IconData(0xe764, fontFamily: 'PhosphorRegular');
  static const envelopeOpen = IconData(0xe216, fontFamily: 'PhosphorRegular');
  static const eye = IconData(0xe220, fontFamily: 'PhosphorRegular');
  static const eyeSlash = IconData(0xe224, fontFamily: 'PhosphorRegular');
  static const fire = IconData(0xe242, fontFamily: 'PhosphorRegular');
  static const forkKnife = IconData(0xe262, fontFamily: 'PhosphorRegular');
  static const gearSix = IconData(0xe272, fontFamily: 'PhosphorRegular');
  static const googleLogo = IconData(0xe292, fontFamily: 'PhosphorRegular');
  static const graduationCap = IconData(0xe62c, fontFamily: 'PhosphorRegular');
  static const hourglassHigh = IconData(0xe2b4, fontFamily: 'PhosphorRegular');
  static const identificationBadge = IconData(
    0xe6f6,
    fontFamily: 'PhosphorRegular',
  );
  static const info = IconData(0xe2ce, fontFamily: 'PhosphorRegular');
  static const kanban = IconData(0xeb54, fontFamily: 'PhosphorRegular');
  static const key = IconData(0xe2d6, fontFamily: 'PhosphorRegular');
  static const linkBreak = IconData(0xe2e4, fontFamily: 'PhosphorRegular');
  static const lock = IconData(0xe2fa, fontFamily: 'PhosphorRegular');
  static const magnifyingGlass = IconData(
    0xe30c,
    fontFamily: 'PhosphorRegular',
  );
  static const minus = IconData(0xe32a, fontFamily: 'PhosphorRegular');
  static const money = IconData(0xe588, fontFamily: 'PhosphorRegular');
  static const moon = IconData(0xe330, fontFamily: 'PhosphorRegular');
  static const note = IconData(0xe348, fontFamily: 'PhosphorRegular');
  static const notePencil = IconData(0xe34c, fontFamily: 'PhosphorRegular');
  static const pauseCircle = IconData(0xe3a0, fontFamily: 'PhosphorRegular');
  static const plus = IconData(0xe3d4, fontFamily: 'PhosphorRegular');
  static const prohibit = IconData(0xe3de, fontFamily: 'PhosphorRegular');
  static const receipt = IconData(0xe3ec, fontFamily: 'PhosphorRegular');
  static const scan = IconData(0xebb6, fontFamily: 'PhosphorRegular');
  static const shoppingBag = IconData(0xe416, fontFamily: 'PhosphorRegular');
  static const signOut = IconData(0xe42a, fontFamily: 'PhosphorRegular');
  static const slidersHorizontal = IconData(
    0xe434,
    fontFamily: 'PhosphorRegular',
  );
  static const smiley = IconData(0xe436, fontFamily: 'PhosphorRegular');
  static const storefront = IconData(0xe470, fontFamily: 'PhosphorRegular');
  static const sun = IconData(0xe472, fontFamily: 'PhosphorRegular');
  static const thumbsUp = IconData(0xe48e, fontFamily: 'PhosphorRegular');
  static const timer = IconData(0xe492, fontFamily: 'PhosphorRegular');
  static const trash = IconData(0xe4a6, fontFamily: 'PhosphorRegular');
  static const userMinus = IconData(0xe4ce, fontFamily: 'PhosphorRegular');
  static const users = IconData(0xe4d6, fontFamily: 'PhosphorRegular');
  static const videoCameraSlash = IconData(
    0xe4dc,
    fontFamily: 'PhosphorRegular',
  );
  static const warningCircle = IconData(0xe4e2, fontFamily: 'PhosphorRegular');
  static const wifiHigh = IconData(0xe4ea, fontFamily: 'PhosphorRegular');
  static const x = IconData(0xe4f6, fontFamily: 'PhosphorRegular');
  static const xCircle = IconData(0xe4f8, fontFamily: 'PhosphorRegular');
  static const warning = IconData(0xe4e0, fontFamily: 'PhosphorRegular');
  static const bell = IconData(0xe0ce, fontFamily: 'PhosphorRegular');
  static const list = IconData(0xe2f0, fontFamily: 'PhosphorRegular');
  static const caretLeft = IconData(0xe138, fontFamily: 'PhosphorRegular');
  static const caretDown = IconData(0xe136, fontFamily: 'PhosphorRegular');
  static const caretUp = IconData(0xe13c, fontFamily: 'PhosphorRegular');
  static const camera = IconData(0xe10e, fontFamily: 'PhosphorRegular');
  static const keyboard = IconData(0xe2d8, fontFamily: 'PhosphorRegular');
  static const playCircle = IconData(0xe3d2, fontFamily: 'PhosphorRegular');
  static const wallet = IconData(0xe68a, fontFamily: 'PhosphorRegular');
  static const tag = IconData(0xe478, fontFamily: 'PhosphorRegular');
  static const star = IconData(0xe46a, fontFamily: 'PhosphorRegular');
  static const heart = IconData(0xe2a8, fontFamily: 'PhosphorRegular');
  static const clockCounterClockwise = IconData(
    0xe1a0,
    fontFamily: 'PhosphorRegular',
  );
  static const hourglassMedium = IconData(
    0xe2b8,
    fontFamily: 'PhosphorRegular',
  );
  static const mapPin = IconData(0xe316, fontFamily: 'PhosphorRegular');
  static const shareNetwork = IconData(0xe408, fontFamily: 'PhosphorRegular');
  static const arrowsClockwise = IconData(
    0xe094,
    fontFamily: 'PhosphorRegular',
  );
  static const envelope = IconData(0xe214, fontFamily: 'PhosphorRegular');
  static const chatCircle = IconData(0xe168, fontFamily: 'PhosphorRegular');
  static const shoppingCart = IconData(0xe41e, fontFamily: 'PhosphorRegular');
  static const iceCream = IconData(0xe804, fontFamily: 'PhosphorRegular');
  static const orangeSlice = IconData(0xed36, fontFamily: 'PhosphorRegular');
  static const drop = IconData(0xe210, fontFamily: 'PhosphorRegular');
  static const leaf = IconData(0xe2da, fontFamily: 'PhosphorRegular');
  static const egg = IconData(0xe812, fontFamily: 'PhosphorRegular');
  static const fish = IconData(0xe728, fontFamily: 'PhosphorRegular');
  static const carrot = IconData(0xed38, fontFamily: 'PhosphorRegular');
  static const pepper = IconData(0xe94a, fontFamily: 'PhosphorRegular');
  static const dotsThree = IconData(0xe1fe, fontFamily: 'PhosphorRegular');
  static const dotsThreeVertical = IconData(
    0xe208,
    fontFamily: 'PhosphorRegular',
  );
  static const receiptX = IconData(0xed40, fontFamily: 'PhosphorRegular');
  static const wifiSlash = IconData(0xe4f2, fontFamily: 'PhosphorRegular');
}

/// Phosphor icons, fill weight.
abstract final class PhosphorIconsFill {
  static const forkKnife = IconData(0xe262, fontFamily: 'PhosphorFill');
  static const kanban = IconData(0xeb54, fontFamily: 'PhosphorFill');
  static const receipt = IconData(0xe3ec, fontFamily: 'PhosphorFill');
  static const slidersHorizontal = IconData(0xe434, fontFamily: 'PhosphorFill');
  static const storefront = IconData(0xe470, fontFamily: 'PhosphorFill');
  static const user = IconData(0xe4c2, fontFamily: 'PhosphorFill');
  static const checkCircle = IconData(0xe184, fontFamily: 'PhosphorFill');
  static const star = IconData(0xe46a, fontFamily: 'PhosphorFill');
  static const heart = IconData(0xe2a8, fontFamily: 'PhosphorFill');
  static const bell = IconData(0xe0ce, fontFamily: 'PhosphorFill');
  static const clock = IconData(0xe19a, fontFamily: 'PhosphorFill');
}
