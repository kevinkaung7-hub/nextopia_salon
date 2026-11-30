import 'package:flutter/foundation.dart';
import '../models/app_user.dart';

/// Remembers who is logged in while the app is open.
/// Screens use ValueListenableBuilder(valueListenable: Session.user ...)
/// to rebuild automatically when someone logs in or out.
class Session {
  static final ValueNotifier<AppUser?> user = ValueNotifier<AppUser?>(null);

  /// Bumped every time a booking is created/changed so the
  /// "My Booking" tab knows to reload.
  static final ValueNotifier<int> bookingsChanged = ValueNotifier<int>(0);
  static void notifyBookingsChanged() => bookingsChanged.value++;

  static AppUser? get current => user.value;
  static bool get isLoggedIn => user.value != null;

  static void login(AppUser u) => user.value = u;
  static void logout() => user.value = null;
}
