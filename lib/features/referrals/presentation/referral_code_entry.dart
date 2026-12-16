import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:customer/core/errors/app_failure.dart';
import 'package:customer/core/theme/prila_theme.dart';
import 'package:customer/features/referrals/domain/referral_overview.dart';
import 'package:customer/l10n/app_localizations.dart';

/// Upper-cases, strips whitespace and anything outside A-Z0-9, and caps the length.
class ReferralCodeFormatter extends TextInputFormatter {
  const ReferralCodeFormatter();

  @override
  TextEditingValue formatEditUpdate(TextEditingValue oldValue, TextEditingValue newValue) {
    final text = normalizeReferralCode(newValue.text);
    return TextEditingValue(text: text, selection: TextSelection.collapsed(offset: text.length));
  }
}

/// Localized inline message for a failed referral submit. Typed via the server's envelope code,
/// never via message text, and never shows a raw exception.
String referralErrorText(AppLocalizations l10n, Object error) {
  final code = error is AppFailure ? error.code : null;
  return switch (referralRejectionFromCode(code)) {
    ReferralRejection.invalid => l10n.referralErrInvalid,
    ReferralRejection.self => l10n.referralErrSelf,
    ReferralRejection.alreadyOnboarded => l10n.referralErrAlreadyOnboarded,
    ReferralRejection.alreadyReferred => l10n.referralErrAlreadyReferred,
    ReferralRejection.disabled => l10n.referralErrDisabled,
    null => l10n.referralErrGeneric,
  };
}

/// Optional "Have a referral code?" entry for the first-time profile setup screen only.
/// Collapsed it is a text link; expanded it is a flat 1dp-bordered input with a clear (x) button that
/// empties and collapses it. The parent owns [controller] and reads the normalized value from it.
class ReferralCodeEntry extends StatefulWidget {
  const ReferralCodeEntry({super.key, required this.controller, this.errorText, this.onChanged, this.enabled = true});

  final TextEditingController controller;

  /// Inline error shown directly under the input.
  final String? errorText;
  final VoidCallback? onChanged;
  final bool enabled;

  @override
  State<ReferralCodeEntry> createState() => _ReferralCodeEntryState();
}

class _ReferralCodeEntryState extends State<ReferralCodeEntry> {
  late bool _open = widget.controller.text.isNotEmpty;

  void _clear() {
    widget.controller.clear();
    setState(() => _open = false);
    widget.onChanged?.call();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final c = context.prilaColors;
    final text = Theme.of(context).textTheme;

    if (!_open) {
      return Align(
        alignment: AlignmentDirectional.centerStart,
        child: TextButton(
          key: const ValueKey('referral-toggle'),
          onPressed: widget.enabled ? () => setState(() => _open = true) : null,
          style: TextButton.styleFrom(minimumSize: const Size(48, 48), padding: const EdgeInsets.symmetric(horizontal: PrilaSpace.sm)),
          child: Text(l10n.haveReferralCode, style: text.labelLarge?.copyWith(color: c.brandAccent, fontWeight: FontWeight.w700)),
        ),
      );
    }

    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(PrilaRadius.input),
      borderSide: BorderSide(color: widget.errorText != null ? c.dropRed : c.borderDefault),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          key: const ValueKey('referral-field'),
          controller: widget.controller,
          enabled: widget.enabled,
          autofocus: true,
          textCapitalization: TextCapitalization.characters,
          textInputAction: TextInputAction.done,
          autocorrect: false,
          enableSuggestions: false,
          inputFormatters: const [ReferralCodeFormatter()],
          style: text.bodyLarge?.copyWith(letterSpacing: 1.5, fontWeight: FontWeight.w700),
          onChanged: (_) => widget.onChanged?.call(),
          decoration: InputDecoration(
            hintText: l10n.referralFieldHint,
            enabledBorder: border,
            focusedBorder: border,
            errorBorder: border,
            suffixIcon: IconButton(
              key: const ValueKey('referral-clear'),
              tooltip: l10n.referralFieldClear,
              icon: const Icon(LucideIcons.x, size: 20),
              onPressed: widget.enabled ? _clear : null,
            ),
          ),
        ),
        if (widget.errorText != null) ...[
          const SizedBox(height: PrilaSpace.xs + 2),
          Text(
            widget.errorText!,
            key: const ValueKey('referral-error'),
            style: text.bodySmall?.copyWith(color: c.dropRed, fontWeight: FontWeight.w600),
          ),
        ],
      ],
    );
  }
}
