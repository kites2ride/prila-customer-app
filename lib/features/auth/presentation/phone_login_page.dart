import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:customer/core/config/bootstrap_models.dart';
import 'package:customer/core/config/bootstrap_provider.dart';
import 'package:customer/core/errors/app_failure.dart';
import 'package:customer/core/errors/error_text.dart';
import 'package:customer/core/widgets/tilt_illustration.dart';
import 'package:customer/features/auth/data/auth_repository.dart';
import 'package:customer/features/auth/data/phone_hint_source.dart';
import 'package:customer/features/auth/presentation/auth_shell.dart';
import 'package:customer/features/auth/presentation/otp_page.dart';
import 'package:customer/features/support/help_router.dart';
import 'package:customer/features/support/presentation/support_widgets.dart' show OutlinePill;
import 'package:customer/l10n/app_localizations.dart';

/// Phone sign-in: illustrated banner + curved phone-entry sheet. The OTP step happens IN PLACE (same
/// [AuthShell]): the header resizes, the step cross-fades and the Back button flips straight back to
/// the phone number. The standalone `/otp` route (restored state / deep link) still exists.
class PhoneLoginPage extends ConsumerStatefulWidget {
  const PhoneLoginPage({super.key, this.initialPhone});

  /// Pre-fills the number (returning from the OTP screen's "Change number").
  final String? initialPhone;

  @override
  ConsumerState<PhoneLoginPage> createState() => _PhoneLoginPageState();
}

class _PhoneLoginPageState extends ConsumerState<PhoneLoginPage> with SingleTickerProviderStateMixin {
  final _controller = TextEditingController();
  final _focus = FocusNode();
  late final TapGestureRecognizer _termsTap;
  late final TapGestureRecognizer _privacyTap;
  var _loading = false;
  String? _error;

  // Entrance: 120 ms idle (lets the splash → login route fade finish its first beat), then hero
  // settles, sheet slides up and the content staggers in.
  late final AnimationController _enterCtl = AnimationController(vsync: this, duration: const Duration(milliseconds: 1120));
  late final Animation<double> _enter = CurvedAnimation(parent: _enterCtl, curve: const Interval(120 / 1120, 1));
  var _entered = false;

  // OTP step (null = phone step).
  String? _otpPhone;
  String? _otpDebug;
  final _otpBusy = ValueNotifier<bool>(false);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_entered) return;
    _entered = true;
    if (MediaQuery.disableAnimationsOf(context)) {
      _enterCtl.value = 1;
    } else {
      _enterCtl.forward();
    }
  }

  @override
  void initState() {
    super.initState();
    _termsTap = TapGestureRecognizer()..onTap = () => _openLegal(ref.read(bootstrapProvider).valueOrNull?.termsUrl ?? kDefaultTermsUrl);
    _privacyTap = TapGestureRecognizer()..onTap = () => _openLegal(ref.read(bootstrapProvider).valueOrNull?.privacyUrl ?? kDefaultPrivacyUrl);
    _controller.text = widget.initialPhone ?? '';
    _controller.addListener(() => setState(() {}));
    _focus.addListener(() => setState(() {}));
    WidgetsBinding.instance.addPostFrameCallback((_) => _maybeAskPhoneHint());
  }

  // Android Phone Number Hint: offered at most once per page session (on open with an empty field,
  // else on the first tap of the empty field). Fills the number; the user still taps Next.
  var _hintAsked = false;

  Future<void> _maybeAskPhoneHint() async {
    if (!mounted || _hintAsked || _otpPhone != null || _controller.text.isNotEmpty) return;
    _hintAsked = true;
    final phone = normalizeIndianMobile(await ref.read(phoneHintSourceProvider).request());
    if (!mounted || phone == null || _controller.text.isNotEmpty) return;
    _controller.value = TextEditingValue(text: phone, selection: TextSelection.collapsed(offset: phone.length));
  }

  @override
  void dispose() {
    _termsTap.dispose();
    _privacyTap.dispose();
    _controller.dispose();
    _focus.dispose();
    _enterCtl.dispose();
    _otpBusy.dispose();
    super.dispose();
  }

  bool get _valid => _controller.text.length == 10;

  Future<void> _openLegal(String? url) async {
    final uri = url == null ? null : Uri.tryParse(url);
    final ok = uri != null && uri.scheme == 'https' && await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!ok && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(AppLocalizations.of(context).legalUnavailable)));
    }
  }

  Future<void> _submit() async {
    if (!_valid || _loading) return;
    final phone = _controller.text.trim();
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final debug = await ref.read(authRepositoryProvider).requestOtp(phone);
      if (!mounted) return;
      setState(() {
        _otpPhone = phone;
        _otpDebug = debug;
      });
    } catch (e) {
      if (!mounted) return;
      final l10n = AppLocalizations.of(context);
      setState(
        () => _error = switch (e) {
          NetworkFailure() => l10n.noInternet,
          AppFailure() when otpErrorText(l10n, e) != null => otpErrorText(l10n, e)!,
          RateLimitFailure() => l10n.otpRateLimited,
          _ => l10n.otpSendFailed,
        },
      );
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  /// "Change number" / Back: flip to the phone step; the number stays filled in.
  void _backToPhone() {
    if (_otpPhone == null || _otpBusy.value) return;
    setState(() {
      _otpPhone = null;
      _otpDebug = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final dark = Theme.of(context).brightness == Brightness.dark;
    final text = Theme.of(context).textTheme;

    final banner = dark ? const Color(0xFF0B1120) : const Color(0xFFEEF2FF);
    final sheet = dark ? const Color(0xFF121212) : Colors.white;
    final ink = dark ? Colors.white : const Color(0xFF0F172A);
    final muted = const Color(0xFF64748B);
    final link = dark ? const Color(0xFF38BDF8) : const Color(0xFF0284C7);
    final ctaBg = _valid ? ink : (dark ? const Color(0xFF1E293B) : const Color(0xFFF1F5F9));
    final ctaFg = _valid ? (dark ? const Color(0xFF0F172A) : Colors.white) : (dark ? const Color(0xFF64748B) : const Color(0xFF94A3B8));

    final otp = _otpPhone != null;
    final phoneStep = KeyedSubtree(
      key: const ValueKey('phone-step'),
      child: AuthStepLayout(
        children: [
          Staggered(
            enter: _enter,
            index: 0,
            child: Text(
              l10n.phoneWhatsYourNumber,
              style: text.headlineSmall?.copyWith(fontSize: 22, fontWeight: FontWeight.w700, letterSpacing: -0.4, color: ink),
            ),
          ),
          const SizedBox(height: 16),
          Staggered(
            enter: _enter,
            index: 1,
            child: Container(
              height: 56,
              padding: const EdgeInsets.symmetric(horizontal: 14),
              decoration: BoxDecoration(
                color: sheet,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: _focus.hasFocus ? ink : (dark ? const Color(0xFF334155) : const Color(0xFFCBD5E1)),
                  width: 1.5,
                ),
              ),
              child: Row(
                children: [
                  Text(
                    '+91',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: ink, fontFeatures: const [FontFeature.tabularFigures()]),
                  ),
                  Container(
                    width: 1,
                    height: 22,
                    margin: const EdgeInsets.symmetric(horizontal: 12),
                    color: dark ? const Color(0xFF334155) : const Color(0xFFE2E8F0),
                  ),
                  Expanded(
                    child: TextField(
                      controller: _controller,
                      focusNode: _focus,
                      autofocus: true,
                      keyboardType: TextInputType.phone,
                      maxLength: 10,
                      autofillHints: const [AutofillHints.telephoneNumberNational],
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      textInputAction: TextInputAction.done,
                      onSubmitted: (_) => _submit(),
                      onTap: _maybeAskPhoneHint,
                      cursorColor: ink,
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: ink, fontFeatures: const [FontFeature.tabularFigures()]),
                      decoration: InputDecoration(
                        hintText: l10n.phoneEnterHint,
                        hintStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w500, color: Color(0xFF94A3B8)),
                        counterText: '',
                        filled: false,
                        isDense: true,
                        border: InputBorder.none,
                        enabledBorder: InputBorder.none,
                        focusedBorder: InputBorder.none,
                        errorBorder: InputBorder.none,
                        disabledBorder: InputBorder.none,
                        contentPadding: EdgeInsets.zero,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (_error != null) ...[
            const SizedBox(height: 10),
            Text(_error!, style: TextStyle(fontSize: 13, color: Theme.of(context).colorScheme.error)),
          ],
        ],
        footer: Staggered(
          enter: _enter,
          index: 2,
          child: Text.rich(
            TextSpan(
              style: TextStyle(fontSize: 12.5, height: 1.4, color: muted),
              children: [
                TextSpan(text: l10n.consentPrefix),
                TextSpan(text: l10n.termsLabel, recognizer: _termsTap, style: TextStyle(color: link, fontWeight: FontWeight.w600)),
                TextSpan(text: l10n.consentAnd),
                TextSpan(text: l10n.privacyLabel, recognizer: _privacyTap, style: TextStyle(color: link, fontWeight: FontWeight.w600)),
              ],
            ),
          ),
        ),
        cta: Staggered(
          enter: _enter,
          index: 3,
          child: Semantics(
            button: true,
            enabled: _valid && !_loading,
            label: l10n.next,
            excludeSemantics: true,
            child: Material(
              color: ctaBg,
              borderRadius: BorderRadius.circular(999),
              child: InkWell(
                borderRadius: BorderRadius.circular(999),
                onTap: _valid && !_loading
                    ? () {
                        HapticFeedback.lightImpact();
                        _submit();
                      }
                    : null,
                child: SizedBox(
                  height: 54,
                  child: Center(
                    child: _loading
                        ? SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2.2, color: ctaFg))
                        : Text(l10n.next, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: ctaFg)),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: (dark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark).copyWith(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: dark ? Brightness.light : Brightness.dark,
        statusBarBrightness: dark ? Brightness.dark : Brightness.light,
      ),
      child: PopScope(
        // On the OTP step the system back gesture returns to the phone number, not out of sign-in.
        canPop: !otp,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) _backToPhone();
        },
        child: Scaffold(
          resizeToAvoidBottomInset: true,
          backgroundColor: banner,
          body: AuthShell(
            bannerColor: banner,
            sheetColor: sheet,
            compact: otp,
            enter: _enter,
            stepKey: otp ? 'otp:$_otpPhone' : 'phone',
            hero: TiltIllustration(
              child: SvgPicture.asset('assets/images/login_vehicles.svg', height: 84, excludeFromSemantics: true),
            ),
            trailing: OutlinePill(
              label: l10n.helpTitle,
              icon: LucideIcons.circleHelp,
              filled: true,
              onTap: () => HelpRouter.open(context, const HelpContext.preLogin()),
            ),
            leading: otp
                ? ValueListenableBuilder<bool>(
                    valueListenable: _otpBusy,
                    builder: (context, busy, _) => Tooltip(
                      message: MaterialLocalizations.of(context).backButtonTooltip,
                      child: Semantics(
                        button: true,
                        enabled: !busy,
                        label: MaterialLocalizations.of(context).backButtonTooltip,
                        excludeSemantics: true,
                        child: Material(
                          color: sheet,
                          shape: const CircleBorder(),
                          child: InkWell(
                            customBorder: const CircleBorder(),
                            onTap: busy ? null : _backToPhone,
                            child: SizedBox(width: 48, height: 48, child: Icon(LucideIcons.arrowLeft, size: 22, color: busy ? muted : ink)),
                          ),
                        ),
                      ),
                    ),
                  )
                : null,
            step: otp
                ? OtpPage(
                    key: ValueKey('otp-$_otpPhone'),
                    phone: _otpPhone!,
                    debugCode: _otpDebug,
                    embedded: true,
                    onChangeNumber: _backToPhone,
                    busy: _otpBusy,
                  )
                : phoneStep,
          ),
        ),
      ),
    );
  }
}
