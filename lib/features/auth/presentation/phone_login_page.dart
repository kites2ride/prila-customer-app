import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:customer/core/config/bootstrap_provider.dart';
import 'package:customer/core/errors/app_failure.dart';
import 'package:customer/core/support/call_support.dart';
import 'package:customer/core/widgets/prila_brand.dart';
import 'package:customer/core/widgets/tilt_illustration.dart';
import 'package:customer/features/auth/data/auth_repository.dart';
import 'package:customer/l10n/app_localizations.dart';

/// Single-step phone sign-in: compact illustrated banner + rounded phone-entry sheet.
class PhoneLoginPage extends ConsumerStatefulWidget {
  const PhoneLoginPage({super.key});

  @override
  ConsumerState<PhoneLoginPage> createState() => _PhoneLoginPageState();
}

class _PhoneLoginPageState extends ConsumerState<PhoneLoginPage> {
  final _controller = TextEditingController();
  final _focus = FocusNode();
  late final TapGestureRecognizer _termsTap;
  late final TapGestureRecognizer _privacyTap;
  var _loading = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _termsTap = TapGestureRecognizer()..onTap = () => _openLegal(ref.read(bootstrapProvider).valueOrNull?.termsUrl);
    _privacyTap = TapGestureRecognizer()..onTap = () => _openLegal(ref.read(bootstrapProvider).valueOrNull?.privacyUrl);
    _controller.addListener(() => setState(() {}));
    _focus.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _termsTap.dispose();
    _privacyTap.dispose();
    _controller.dispose();
    _focus.dispose();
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
      context.push('/otp', extra: {'phone': phone, 'debugCode': debug});
    } catch (e) {
      if (mounted) setState(() => _error = e is AppFailure ? e.message : 'Failed to send OTP');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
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
    final bannerHeight = (MediaQuery.sizeOf(context).height * 0.24).clamp(170.0, 260.0);

    final ctaBg = _valid ? ink : (dark ? const Color(0xFF1E293B) : const Color(0xFFF1F5F9));
    final ctaFg = _valid ? (dark ? const Color(0xFF0F172A) : Colors.white) : (dark ? const Color(0xFF64748B) : const Color(0xFF94A3B8));

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: (dark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark).copyWith(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: dark ? Brightness.light : Brightness.dark,
        statusBarBrightness: dark ? Brightness.dark : Brightness.light,
      ),
      child: Scaffold(
        resizeToAvoidBottomInset: true,
        backgroundColor: banner,
        body: Column(
          children: [
            // ── Banner ─────────────────────────────────────────────
            SizedBox(
              height: bannerHeight,
              child: Stack(
                children: [
                  Positioned(
                    right: 12,
                    bottom: 0,
                    child: TiltIllustration(
                      child: SvgPicture.asset('assets/images/login_vehicles.svg', height: bannerHeight * 0.4, excludeFromSemantics: true),
                    ),
                  ),
                  SafeArea(
                    bottom: false,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(20, 12, 16, 0),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const PrilaWordmark(height: 32),
                          const Spacer(),
                          _HelpPill(label: l10n.helpTitle, onTap: () => callSupport(context, ref)),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            // ── Sheet ──────────────────────────────────────────────
            Expanded(
              child: Container(
                width: double.infinity,
                decoration: BoxDecoration(color: sheet, borderRadius: const BorderRadius.vertical(top: Radius.circular(24))),
                child: SafeArea(
                  top: false,
                  child: LayoutBuilder(
                    builder: (context, box) => SingleChildScrollView(
                      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                      padding: const EdgeInsets.fromLTRB(20, 24, 20, 16),
                      child: ConstrainedBox(
                        constraints: BoxConstraints(minHeight: box.maxHeight - 40),
                        child: IntrinsicHeight(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Text(
                                l10n.phoneWhatsYourNumber,
                                style: text.headlineSmall?.copyWith(fontSize: 22, fontWeight: FontWeight.w700, letterSpacing: -0.4, color: ink),
                              ),
                              const SizedBox(height: 16),
                              Container(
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
                              if (_error != null) ...[
                                const SizedBox(height: 10),
                                Text(_error!, style: TextStyle(fontSize: 13, color: Theme.of(context).colorScheme.error)),
                              ],
                              const Spacer(),
                              const SizedBox(height: 16),
                              Text.rich(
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
                              const SizedBox(height: 14),
                              Semantics(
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
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _HelpPill extends StatelessWidget {
  const _HelpPill({required this.label, required this.onTap});
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      child: Material(
        color: Colors.white,
        shape: const StadiumBorder(side: BorderSide(color: Color(0xFFE2E8F0))),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: onTap,
          child: SizedBox(
            height: 36,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(LucideIcons.circleHelp, size: 16, color: Color(0xFF0F172A)),
                  const SizedBox(width: 6),
                  Text(label, style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600, color: Color(0xFF0F172A))),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
