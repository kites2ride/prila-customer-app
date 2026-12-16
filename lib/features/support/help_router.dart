import 'package:flutter/material.dart';
import 'package:customer/features/support/presentation/faqs_page.dart';
import 'package:customer/features/support/presentation/live_trip_help_sheet.dart';
import 'package:customer/features/support/presentation/login_help_sheet.dart';

/// Where a Help tap came from. Every Help button in the app opens support through [HelpRouter.open]
/// with one of these, so the destination never depends on which screen happened to render the button.
sealed class HelpContext {
  const HelpContext();

  /// Login screen: no session yet, so no authenticated calls.
  const factory HelpContext.preLogin() = PreLoginHelp;

  /// Account tab and Settings: the full FAQs page.
  const factory HelpContext.general() = GeneralHelp;

  /// Verification screens: FAQs with the account topic first.
  const factory HelpContext.kyc() = KycHelp;

  /// A finished ride (Ride details): FAQs with the ride context; the ride id rides along with tickets.
  const factory HelpContext.ride(String rideId) = RideHelp;

  /// A live trip: a compact action sheet (share, call, emergency) instead of articles.
  const factory HelpContext.activeRide(String rideId) = ActiveRideHelp;

  /// The ride this help request is about, if any.
  String? get rideId => switch (this) {
    RideHelp(:final id) || ActiveRideHelp(:final id) => id,
    _ => null,
  };

  /// FAQ topic ids shown first (the rest keep their order below them).
  List<String> get priorityTopics => switch (this) {
    RideHelp() => const ['rides', 'safety'],
    KycHelp() => const ['account'],
    _ => const [],
  };
}

class PreLoginHelp extends HelpContext {
  const PreLoginHelp();
}

class GeneralHelp extends HelpContext {
  const GeneralHelp();
}

class KycHelp extends HelpContext {
  const KycHelp();
}

class RideHelp extends HelpContext {
  const RideHelp(this.id);
  final String id;
}

class ActiveRideHelp extends HelpContext {
  const ActiveRideHelp(this.id);
  final String id;
}

/// The single entry point for support. Never call the FAQ pages or help sheets directly from a screen.
class HelpRouter {
  const HelpRouter._();

  static Future<void> open(BuildContext context, HelpContext help) =>
      switch (help) {
        PreLoginHelp() => showLoginHelpSheet(context),
        ActiveRideHelp(:final id) => showLiveTripHelpSheet(context, rideId: id),
        GeneralHelp() || KycHelp() || RideHelp() => Navigator.of(
          context,
        ).push(MaterialPageRoute<void>(builder: (_) => FaqsPage(help: help))),
      };
}
