import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:customer/core/config/bootstrap_provider.dart';
import 'package:flutter/services.dart';
import 'package:customer/features/profile/data/account_profile.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:customer/core/config/app_env.dart';
import 'package:customer/core/errors/app_failure.dart';
import 'package:customer/core/errors/error_text.dart';
import 'package:customer/core/widgets/otp_boxes.dart';
import 'package:customer/core/layout/responsive.dart';
import 'package:customer/core/theme/prila_theme.dart';
import 'package:customer/core/widgets/prila_button.dart';
import 'package:customer/core/widgets/prila_map.dart' show mapStylesProvider;
import 'package:customer/features/auth/data/auth_repository.dart';
import 'package:customer/features/auth/data/sms_code_source.dart';
import 'package:customer/features/home/application/current_area.dart';
import 'package:customer/features/places/data/places_repository.dart' show myPlacesProvider;
import 'package:customer/features/auth/presentation/auth_shell.dart';
import 'package:customer/features/account/domain/account_deleted_info.dart';
import 'package:customer/features/account/presentation/account_deleted_dialog.dart';
import 'package:customer/l10n/app_localizations.dart';

/// Warms what Home paints first (map style, area chip, saved places) while the green "verified"
/// pause plays, so Home opens populated. Fire-and-forget; errors are ignored (Home retries anyway).
/// None of these watch the session providers, so reading them before they are invalidated is safe.
/// Overridden with a no-op in widget tests.
final homeWarmupProvider = Provider<void Function()>((ref) => () {
      for (final f in <Future<Object?> Function()>[
        () => ref.read(mapStylesProvider.future),
        () => ref.read(currentAreaProvider.future),
        () => ref.read(myPlacesProvider.future),
      ]) {
        try {
          unawaited(f().then<void>((_) {}, onError: (Object _) {}));
        } catch (_) {}
      }
    });

class OtpPage extends ConsumerStatefulWidget {
  const OtpPage({super.key, required this.phone, this.debugCode, this.embedded = false, this.onChangeNumber, this.busy});

  final String phone;
  final String? debugCode;

  /// Rendered inside the sign-in shell (`PhoneLoginPage`) instead of as its own route: no Scaffold /
  /// app bar, "Change" calls [onChangeNumber] to flip back to the phone step in place.
  final bool embedded;
  final VoidCallback? onChangeNumber;

  /// Embedded only: true while a code is being verified, so the host can lock its Back button.
  final ValueNotifier<bool>? busy;

  /// `+91 98765 43210` for a bare 10-digit number; anything else is shown as given.
  static String formatPhone(String p) {
    final d = p.replaceAll(RegExp(r'[\s-]'), '');
    final m = RegExp(r'^(?:\+?91)?(\d{5})(\d{5})$').firstMatch(d);
    return m == null ? p : '+91 ${m[1]} ${m[2]}';
  }

  @override
  ConsumerState<OtpPage> createState() => _OtpPageState();
}

class _OtpPageState extends ConsumerState<OtpPage> {
  /// Wait before "Resend OTP" unlocks (the server rate-limits requests anyway).
  static const _resendWait = 30;

  /// Digits in the code the server just sent.
  int get _otpDigits => ref.read(authRepositoryProvider).otpLength;

  var _otpCode = '';
  var _loading = false;
  var _resending = false;
  var _secondsLeft = _resendWait;
  // Bumped on resend so the boxes rebuild empty (or with the new demo code).
  var _boxesGeneration = 0;
  late int _otpLength = _otpDigits;
  Timer? _timer;
  String? _error;
  // Red outline on the cells after a wrong code; cleared the moment the rider edits a digit.
  var _codeError = false;
  // Code accepted: green cells + button stays busy until the next screen takes over (no flash back to "Verify").
  var _verified = false;
  // Android SMS auto-read: bumped on every (re)start / dispose so a stale SMS result is ignored.
  late final SmsCodeSource _sms;
  var _smsGen = 0;

  @override
  void initState() {
    super.initState();
    _startCountdown();
    _sms = ref.read(smsCodeSourceProvider);
    _listenForSms();
    if (kDebugMode) {
      // Only needed for a future zero-tap SMS template (debug and release hashes differ).
      _sms.appSignature().then((h) {
        if (h != null) debugPrint('Prila SMS app hash: $h');
      });
    }
    // Only a DEMO_OTP=true build (see AppEnv.demoOtp); every other build waits for the SMS code.
    // Never auto-fill an OTP a server sends in a normal release build.
    if (AppEnv.showDebugOtp) {
      // Pre-fill only a code the server really returned (non-prod dev backend). Never fake digits:
      // with SMS_PROVIDER=msg91 the server sends no code, so the rider types the SMS code.
      final code = widget.debugCode;
      if (code != null && code.isNotEmpty) {
        _otpCode = code;
        _otpLength = code.length;
      }
    }
  }

  void _startCountdown([int seconds = _resendWait]) {
    _timer?.cancel();
    _secondsLeft = seconds;
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) return t.cancel();
      setState(() => _secondsLeft--);
      if (_secondsLeft <= 0) t.cancel();
    });
  }

  /// Waits for the OTP SMS (Android only; a no-op elsewhere). A code the rider allows fills the boxes
  /// and verifies exactly like a typed full code.
  void _listenForSms() {
    final gen = ++_smsGen;
    _sms.listen(digits: _otpDigits).then((code) {
      if (!mounted || gen != _smsGen || code == null || _loading || _verified) return;
      setState(() {
        _otpCode = code;
        _otpLength = code.length;
        _codeError = false;
        _error = null;
        _boxesGeneration++; // rebuild the boxes showing the SMS code
      });
      _verify();
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _smsGen++;
    unawaited(_sms.cancel());
    super.dispose();
  }

  Future<void> _resend() async {
    if (_resending || _loading || _secondsLeft > 0) return;
    setState(() {
      _resending = true;
      _error = null;
      _codeError = false;
    });
    try {
      final debug = await ref
          .read(authRepositoryProvider)
          .requestOtp(widget.phone);
      if (!mounted) return;
      setState(() {
        _otpCode = AppEnv.showDebugOtp ? (debug ?? '') : '';
        _otpLength = _otpCode.isNotEmpty ? _otpCode.length : _otpDigits;
        _boxesGeneration++; // fresh, empty boxes: no stale digits from the previous code
      });
      _startCountdown();
      _listenForSms(); // a new SMS is on its way
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AppLocalizations.of(context).otpResent)),
      );
    } catch (e) {
      if (!mounted) return;
      final l10n = AppLocalizations.of(context);
      if (e is RateLimitFailure) {
        // 429: honour the server's cooldown (Retry-After) instead of letting the rider hammer Resend.
        final wait = (e.retryAfter?.inSeconds ?? _resendWait).clamp(1, 3600);
        setState(() => _error = otpErrorText(l10n, e) ?? l10n.otpRateLimited);
        _startCountdown(wait);
      } else {
        setState(
          () => _error = e is NetworkFailure
              ? l10n.noInternet
              : otpErrorText(l10n, e) ?? l10n.otpSendFailed,
        );
      }
    } finally {
      if (mounted) setState(() => _resending = false);
    }
  }

  /// The OTP page is pushed from the login page, so popping returns to the number field (still filled).
  /// Without a back stack (deep link / restored state) the number is handed back explicitly.
  /// Also used by the app-bar arrow and the system back gesture: the keyboard is dismissed first so it
  /// doesn't hang over the previous screen during the transition.
  Future<void> _changeNumber() async {
    if (widget.embedded) {
      widget.onChangeNumber?.call();
      return;
    }
    final hadFocus = FocusManager.instance.primaryFocus != null;
    FocusManager.instance.primaryFocus?.unfocus();
    if (hadFocus) await Future<void>.delayed(const Duration(milliseconds: 120));
    if (!mounted) return;
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/login', extra: {'phone': widget.phone});
    }
  }

  /// `00:30` style, tabular so the digits don't jitter while counting down.
  static String _mmss(int seconds) =>
      '${(seconds ~/ 60).toString().padLeft(2, '0')}:${(seconds % 60).toString().padLeft(2, '0')}';

  Future<void> _verify() async {
    // Double taps (button + keyboard "done" / auto-submit) must never start two verifications.
    if (_loading || _verified || !mounted) return;
    // Incomplete code: the Verify button is disabled for this too.
    if (_otpCode.length != _otpLength) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    widget.busy?.value = true;
    final bool isNewUser;
    try {
      isNewUser = await ref.read(authRepositoryProvider).verifyOtp(widget.phone, _otpCode.trim());
    } catch (e) {
      widget.busy?.value = false;
      if (!mounted) return;
      final l10n = AppLocalizations.of(context);
      if (e is AppFailure && e.code == 'ACCOUNT_DELETED') {
        // Deleted account: no session was issued. Explain restore options and stay off /home.
        setState(() {
          _loading = false;
          _error = otpErrorText(l10n, e);
          _otpCode = '';
          _boxesGeneration++;
        });
        // Drop the keyboard first so the popup doesn't open mid-resize (same settle as "Change number").
        _smsGen++;
        final hadFocus = FocusManager.instance.primaryFocus != null;
        FocusManager.instance.primaryFocus?.unfocus();
        HapticFeedback.mediumImpact();
        if (hadFocus) await Future<void>.delayed(const Duration(milliseconds: 120));
        if (!mounted) return;
        await showAccountDeletedDialog(
          context,
          AccountDeletedInfo.fromJson(e is ServerFailure ? e.details : null),
          phone: widget.phone,
        );
        return;
      }
      setState(() {
        _loading = false;
        _error = switch (e) {
          NetworkFailure() => l10n.noInternet,
          AppFailure() when otpErrorText(l10n, e) != null => otpErrorText(l10n, e)!,
          RateLimitFailure() => l10n.otpRateLimited,
          AppFailure(:final message) => message,
          _ => l10n.otpInvalid,
        };
        // Wrong code: start the boxes over (a fresh generation) so the next digit re-triggers auto-verify.
        _otpCode = '';
        _codeError = true;
        _boxesGeneration++;
      });
      return;
    }
    if (!mounted) return;
    await _handOff(isNewUser ? '/profile-setup' : '/home');
  }

  /// Success: confirm (haptic + green cells), drop the keyboard so the next screen does not open
  /// mid-resize, then navigate exactly once. The session providers are refreshed after the route
  /// change: refreshing them first re-ran the router redirect from /login and raced this `go`.
  Future<void> _handOff(String target) async {
    HapticFeedback.lightImpact();
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() => _verified = true);
    _smsGen++;
    unawaited(_sms.cancel());
    // Existing riders land on Home: start its first reads during the pause below.
    if (target == '/home') ref.read(homeWarmupProvider)();
    if (!MediaQuery.disableAnimationsOf(context)) {
      await Future<void>.delayed(const Duration(milliseconds: 380));
    }
    if (!mounted) return;
    final router = GoRouter.of(context);
    router.go(target);
    ref.invalidate(authSessionProvider);
    ref.invalidate(accountProfileProvider);
    // Re-read bootstrap now that requests carry the rider's token: per-user parts (the "new users only" Home
    // promo) were answered for a signed-out caller at splash. Failures fall back to the cached copy.
    unawaited(ref.read(bootstrapProvider.notifier).refresh());
  }

  List<Widget> _content(ThemeData base, AppLocalizations l10n, Color muted) => [
        Text(
          l10n.otpTitle,
          style: base.textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 4),
        Wrap(
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 4,
          children: [
            Text(
              OtpPage.formatPhone(widget.phone),
              key: const ValueKey('otp-phone'),
              style: base.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w600,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
            TextButton(
              onPressed: _loading ? null : _changeNumber,
              child: Text(l10n.otpChangeNumber),
            ),
          ],
        ),
        const SizedBox(height: 24),
        OtpBoxes(
          key: ValueKey(_boxesGeneration),
          // Fixed per code (set on mount / resend), never derived from the typed text.
          length: _otpLength,
          initialCode: _otpCode, // pre-filled only in demo / debug builds (empty otherwise)
          hasError: _codeError,
          success: _verified,
          successColor: context.prilaColors.pickupGreen,
          onChanged: (code) => setState(() {
            _otpCode = code;
            if (_codeError || _error != null) {
              _codeError = false;
              _error = null;
            }
          }),
          onCompleted: (_) => _verify(),
        ),
        if (_error != null) ...[
          const SizedBox(height: 12),
          Text(
            _error!,
            style: TextStyle(color: base.colorScheme.error),
            key: const ValueKey('otp-error'),
          ),
        ],
        const SizedBox(height: 12),
        if (_secondsLeft > 0)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 14),
            child: Text(
              l10n.otpResendIn(_mmss(_secondsLeft)),
              style: base.textTheme.bodyMedium?.copyWith(
                color: muted,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          )
        else
          TextButton(
            onPressed: _resending || _loading ? null : _resend,
            child: _resending
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : Text(l10n.otpResend),
          ),
      ];

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final base = Theme.of(context);
    final primary = base.colorScheme.primary;
    final muted = context.prilaColors.textMuted;
    final cta = PrilaButton(
      label: l10n.verifyOtp,
      minHeight: 52,
      onPressed: _otpCode.length == _otpLength ? _verify : null,
      loading: _loading,
    );
    // Pin every accent on this screen to colorScheme.primary (no stray Material purple / brand accent).
    final themed = base.copyWith(
      textSelectionTheme: TextSelectionThemeData(
        cursorColor: primary,
        selectionHandleColor: primary,
        selectionColor: primary.withValues(alpha: 0.2),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: primary,
          minimumSize: const Size(48, 48),
          textStyle: base.textTheme.labelLarge?.copyWith(fontSize: 14),
        ),
      ),
    );
    if (widget.embedded) {
      return Theme(
        data: themed,
        child: AuthStepLayout(cta: cta, children: _content(base, l10n, muted)),
      );
    }
    return Theme(
      data: themed,
      child: PopScope(
        canPop: false, // intercept so the keyboard is dismissed before the pop
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop && !_loading) _changeNumber();
        },
        child: Scaffold(
          appBar: AppBar(
            leading: BackButton(onPressed: _loading ? null : _changeNumber),
          ),
          body: PrilaFormLayout(
            bottom: cta,
            children: _content(base, l10n, muted),
          ),
        ),
      ),
    );
  }
}
