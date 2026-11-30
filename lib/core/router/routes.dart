/// All route paths in one place.
///
/// Student-only routes live under `/s`, staff-only under `/staff`. The role
/// guard in `role_redirect.dart` relies on these prefixes.
abstract final class Routes {
  static const splash = '/splash';
  static const signIn = '/sign-in';

  // Student
  static const studentRoot = '/s';
  static const studentHome = '/s/home';
  static String stallMenu(String stallId) => '/s/home/stalls/$stallId';
  static const cart = '/s/home/cart';
  static const studentOrders = '/s/orders';
  static String order(String orderId) => '/s/orders/$orderId';
  static const studentProfile = '/s/profile';
  static const joinStaff = '/s/profile/join-staff';

  // Staff
  static const staffRoot = '/staff';
  static const staffBoard = '/staff/board';
  static String staffOrder(String orderId) => '/staff/board/orders/$orderId';
  static const staffScan = '/staff/board/scan';
  static const staffMenu = '/staff/menu';
  static const staffSettings = '/staff/settings';
  static const staffProfile = '/staff/profile';
}
