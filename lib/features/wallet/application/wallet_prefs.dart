import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// How the rider usually pays the driver. Display preference only for now: the ride is still
/// recorded as cash and the rider settles with the driver directly (cash or any UPI app).
enum PaymentPref { upi, cash }

final paymentPrefProvider = StateNotifierProvider<PaymentPrefController, PaymentPref>((ref) => PaymentPrefController());

class PaymentPrefController extends StateNotifier<PaymentPref> {
  PaymentPrefController() : super(PaymentPref.cash) {
    _load();
  }

  static const _key = 'prila_payment_pref';

  Future<void> _load() async {
    try {
      final raw = (await SharedPreferences.getInstance()).getString(_key);
      if (raw == 'upi') state = PaymentPref.upi;
    } catch (_) {
      // keep the default
    }
  }

  Future<void> set(PaymentPref p) async {
    state = p;
    try {
      await (await SharedPreferences.getInstance()).setString(_key, p.name);
    } catch (_) {
      // preference just won't persist this time
    }
  }
}

/// A promo code the rider saved in Wallet. The booking screen pre-fills it and the server decides
/// at estimate time whether it is valid and how much it saves.
final pendingCouponProvider = StateProvider<String?>((ref) => null);
