import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:customer/features/student/presentation/student_perks_showcase_page.dart';
import 'package:customer/features/student/presentation/student_verification_screen.dart';
import 'package:customer/core/config/bootstrap_provider.dart';
import 'package:customer/core/storage/secure_store.dart';
import 'package:customer/features/account/presentation/account_feature_page.dart';
import 'package:customer/features/account/presentation/coming_soon_page.dart';
import 'package:customer/features/account/presentation/saved_places_page.dart';
import 'package:customer/features/account/presentation/settings_page.dart';
import 'package:customer/features/settings/application/shortcut_target.dart';
import 'package:customer/features/settings/presentation/app_shortcuts_page.dart';
import 'package:customer/features/profile/presentation/profile_page.dart';
import 'package:customer/features/profile/presentation/profile_setup_page.dart';
import 'package:customer/features/auth/data/auth_repository.dart';
import 'package:customer/features/auth/presentation/otp_page.dart';
import 'package:customer/features/auth/presentation/phone_login_page.dart';
import 'package:customer/features/gates/presentation/maintenance_page.dart';
import 'package:customer/features/gates/presentation/update_page.dart';
import 'package:customer/features/home/presentation/home_shell.dart';
import 'package:customer/features/notifications/presentation/notifications_page.dart';
import 'package:customer/features/onboarding/presentation/permissions_page.dart';
import 'package:customer/features/booking/application/booking_draft.dart';
import 'package:customer/features/booking/presentation/confirm_ride_page.dart';
import 'package:customer/features/booking/presentation/pin_picker_page.dart';
import 'package:customer/features/booking/presentation/search_place_page.dart';
import 'package:customer/features/rides/presentation/rate_ride_page.dart';
import 'package:customer/features/referrals/presentation/customer_referral_page.dart';
import 'package:customer/features/wallet/coupons_page.dart';
import 'package:customer/features/wallet/presentation/prila_credits_page.dart';
import 'package:customer/features/rides/presentation/trip_details_page.dart';
import 'package:customer/features/rides/presentation/ride_tracking_page.dart';
import 'package:customer/features/splash/presentation/splash_page.dart';
import 'package:customer/core/widgets/prila_morph_page.dart';

final appRouterProvider = Provider<GoRouter>((ref) {
  final refresh = ValueNotifier(0);
  ref.listen(authSessionProvider, (_, __) => refresh.value++);
  ref.listen(bootstrapProvider, (_, __) => refresh.value++);

  return GoRouter(
    initialLocation: '/splash',
    refreshListenable: refresh,
    routes: [
      GoRoute(path: '/splash', builder: (_, __) => const SplashPage()),
      GoRoute(path: '/permissions', pageBuilder: (_, state) => prilaMorphPage(state: state, child: const PermissionsPage())),
      GoRoute(
        path: '/login',
        // `extra.phone` hands the number back from "Change number" when the OTP page has no back stack.
        pageBuilder: (_, state) => prilaMorphPage(
          state: state,
          child: PhoneLoginPage(initialPhone: (state.extra as Map<String, dynamic>?)?['phone'] as String?),
        ),
      ),
      GoRoute(
        path: '/otp',
        builder: (_, state) {
          final extra = state.extra as Map<String, dynamic>? ?? {};
          return OtpPage(
            phone: extra['phone'] as String? ?? '',
            debugCode: extra['debugCode'] as String?,
          );
        },
      ),
      // Same soft fade-up as Home, so the step after a verified OTP never hard-slides in.
      GoRoute(path: '/profile-setup', pageBuilder: (_, state) => prilaMorphPage(state: state, child: const ProfileSetupPage())),
      GoRoute(path: '/home', pageBuilder: (_, state) => prilaMorphPage(state: state, child: const HomeShell(), quick: true)),
      GoRoute(path: '/notifications', builder: (_, __) => const NotificationsPage()),
      GoRoute(path: '/coupons', builder: (_, state) => const CouponsPage()),
      GoRoute(path: '/credits', builder: (_, __) => const PrilaCreditsPage()),
      GoRoute(path: '/referrals', builder: (_, __) => const CustomerReferralPage()),
      GoRoute(path: '/saved-places', builder: (_, __) => const SavedPlacesPage()),
      GoRoute(path: '/settings', builder: (_, __) => const SettingsPage()),
      GoRoute(path: '/settings/shortcuts', builder: (_, __) => const AppShortcutsPage()),
      GoRoute(path: '/profile', builder: (_, __) => const ProfilePage()),
      GoRoute(path: '/student-perks', builder: (_, __) => const StudentPerksShowcasePage()),
      GoRoute(path: '/student-verification', builder: (_, __) => const StudentVerificationScreen()),
      GoRoute(
        path: '/coming-soon/:id',
        redirect: (_, state) => ComingSoonPage.knows(state.pathParameters['id'] ?? '') ? null : '/home',
        builder: (_, state) => ComingSoonPage(id: state.pathParameters['id'] ?? ''),
      ),
      // Account items are described by the server (bootstrap `account`). Register a dedicated route
      // for an item's id ABOVE this one when it gets a real screen.
      GoRoute(path: '/account/:slug', builder: (_, state) => AccountItemPage(slug: state.pathParameters['slug'] ?? '')),
      // Booking: search (set_route) → optional map pin → confirm (quote_ready).
      GoRoute(
        path: '/book',
        builder: (_, state) => SearchPlacePage(
          focus: state.uri.queryParameters['focus'] == 'pickup' ? TripEnd.pickup : TripEnd.drop,
        ),
      ),
      GoRoute(
        path: '/book/map',
        builder: (_, state) => PinPickerPage(
          end: state.uri.queryParameters['end'] == 'pickup' ? TripEnd.pickup : TripEnd.drop,
        ),
      ),
      GoRoute(path: '/book/confirm', builder: (_, state) => ConfirmRidePage(
        fromRecent: state.extra == 'recent',
        initialEstimate: state.extra is Map<String, dynamic> ? state.extra as Map<String, dynamic> : null,
      )),
      GoRoute(
        path: '/ride/:id',
        builder: (_, state) => RideTrackingPage(rideId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: '/trip/:id',
        builder: (_, state) => TripDetailsPage(
          rideId: state.pathParameters['id'],
          trip: state.extra is Map ? (state.extra as Map).cast<String, dynamic>() : null,
        ),
      ),
      GoRoute(
        path: '/ride/:id/rate',
        builder: (_, state) => RateRidePage(rideId: state.pathParameters['id']!),
      ),
      GoRoute(path: '/maintenance', builder: (_, __) => const MaintenancePage()),
      GoRoute(
        path: '/update',
        builder: (_, state) => UpdatePage(requiredUpdate: state.uri.queryParameters['required'] == '1'),
      ),
    ],
    redirect: (context, state) async {
      // `prila://book?...` / `prila://rides` (pinned launcher icons): keep the target in memory and let
      // Home resume it once the rider is signed in. Cold start goes through Splash first.
      final shortcut = ShortcutTarget.fromUri(state.uri);
      if (shortcut != null) {
        ref.read(pendingShortcutProvider.notifier).state = shortcut;
        return ref.read(bootstrapProvider).valueOrNull == null ? '/splash' : '/home';
      }
      final loc = state.matchedLocation;
      if (loc == '/splash') return null;

      final boot = ref.read(bootstrapProvider);
      final cfg = boot.valueOrNull;
      if (cfg != null && cfg.maintenanceEnabled && loc != '/maintenance') {
        return '/maintenance';
      }
      if (loc == '/maintenance' && (cfg == null || !cfg.maintenanceEnabled)) {
        return '/home';
      }

      if (cfg != null) {
        final info = await PackageInfo.fromPlatform();
        final build = int.tryParse(info.buildNumber) ?? 0;
        if (cfg.updateMode == 'required' && loc != '/update') {
          return '/update?required=1';
        }
        if (cfg.updateMode == 'optional' &&
            loc == '/home' &&
            cfg.latestBuild > 0 &&
            build < cfg.latestBuild) {
          // optional gate once — handled lightly: allow home, no hard redirect
        }
      }

      final store = ref.read(secureStoreProvider);
      final perms = await store.read(SecureStore.permissionsDoneKey);
      final authed = await ref.read(authRepositoryProvider).hasSession();

      if (perms != '1' && loc != '/permissions') return '/permissions';
      if (perms == '1' && !authed && loc != '/login' && loc != '/otp') return '/login';
      // Signed in but Basic Details unfinished: nothing else is reachable, whatever the token says.
      if (authed && await store.read(SecureStore.profileCompletedKey) == '0') {
        return loc == '/profile-setup' ? null : '/profile-setup';
      }
      if (authed && (loc == '/login' || loc == '/otp' || loc == '/permissions')) return '/home';
      return null;
    },
  );
});
