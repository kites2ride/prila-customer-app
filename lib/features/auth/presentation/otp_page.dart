import 'dart:math' show Random;

import 'package:flutter/material.dart';
import 'package:customer/features/profile/data/account_profile.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:customer/core/config/app_env.dart';
import 'package:customer/core/errors/app_failure.dart';
import 'package:customer/core/widgets/otp_boxes.dart';
import 'package:customer/core/layout/responsive.dart';
import 'package:customer/core/widgets/prila_button.dart';
import 'package:customer/features/auth/data/auth_repository.dart';
import 'package:customer/l10n/app_localizations.dart';

class OtpPage extends ConsumerStatefulWidget {
  const OtpPage({super.key, required this.phone, this.debugCode});

  final String phone;
  final String? debugCode;

  @override
  ConsumerState<OtpPage> createState() => _OtpPageState();
}

class _OtpPageState extends ConsumerState<OtpPage> {
  var _otpCode = '';
  var _loading = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    // Debug builds or a DEMO_OTP demo build only (SMS provider not set up yet, see AppEnv.demoOtp).
    // Never auto-fill an OTP a server sends in a normal release build.
    if (AppEnv.showDebugOtp) {
      // TEMP (no SMS provider yet): show the server's code when it sent one; otherwise fill random
      // digits so the boxes are never empty in a demo. A random code is only for looks: the server
      // checks the real one, so login succeeds only when `debugCode` came from the server.
      // TODO(sms): remove with AppEnv.demoOtp once the SMS provider is live.
      _otpCode = widget.debugCode ?? _randomDemoCode();
    }
  }

  String _randomDemoCode() {
    final r = Random();
    return List.generate(6, (_) => r.nextInt(10)).join();
  }

  Future<void> _verify() async {
    // Double taps (button + keyboard "done" / auto-submit) must never start two verifications.
    if (_loading || !mounted) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final isNewUser = await ref.read(authRepositoryProvider).verifyOtp(widget.phone, _otpCode.trim());
      ref.invalidate(authSessionProvider);
      ref.invalidate(accountProfileProvider);
      if (!mounted) return;
      context.go(isNewUser ? '/profile-setup' : '/home');
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = e is AppFailure ? e.message : 'Invalid OTP');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(),
      body: PrilaFormLayout(
        bottom: PrilaButton(label: l10n.verifyOtp, onPressed: _verify, loading: _loading),
        children: [
          Text(l10n.otpTitle, style: Theme.of(context).textTheme.headlineSmall),
          const SizedBox(height: 8),
          Text(l10n.otpSubtitle(widget.phone), style: Theme.of(context).textTheme.bodyMedium),
          const SizedBox(height: 28),
          OtpBoxes(
            // Server codes are 4 digits; match the box count to whatever is actually prefilled
            // (falls back to 6 boxes when nothing is prefilled yet, e.g. real SMS entry later).
            length: _otpCode.isNotEmpty ? _otpCode.length : 6,
            initialCode: _otpCode, // pre-filled only in demo / debug builds (empty otherwise)
            onChanged: (code) => setState(() => _otpCode = code),
            onCompleted: (_) => _verify(),
          ),
          if (_error != null) ...[
            const SizedBox(height: 12),
            Text(_error!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
          ],
        ],
      ),
    );
  }
}
