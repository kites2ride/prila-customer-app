import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Home shell tab indexes (bottom nav order).
abstract final class HomeTabs {
  static const home = 0;
  static const rides = 1;
  static const wallet = 2;
  static const account = 3;
}

/// One-shot "switch the Home shell to this tab" request (promo banners, push taps, inbox links).
/// [HomeShell] applies it, then clears it back to null. Navigate with `go('/home')` first, then set it.
final homeTabRequestProvider = StateProvider<int?>((ref) => null);
