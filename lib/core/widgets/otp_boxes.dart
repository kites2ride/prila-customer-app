import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Uber/Rapido style code entry: ONE hidden [TextField] owns the keyboard, focus, SMS autofill and
/// paste; [length] flat digit cells just display it. Because the field has no visible text there is no
/// caret, selection handle or magnifier. Tapping a cell focuses the field.
class OtpBoxes extends StatefulWidget {
  const OtpBoxes({
    super.key,
    required this.length,
    required this.onCompleted,
    this.onChanged,
    this.initialCode = '',
    this.autofocus = true,
    this.hasError = false,
    this.success = false,
    this.successColor,
  });

  final int length;
  final ValueChanged<String> onCompleted;
  final ValueChanged<String>? onChanged;

  /// Digits shown at start (demo builds pre-fill the server's code).
  final String initialCode;

  /// Focus on mount so the keyboard is up and SMS autofill has a target.
  final bool autofocus;

  /// Error outline (1.5dp, colorScheme.error) on every cell. The parent clears it when [onChanged] fires.
  final bool hasError;

  /// Code accepted: cells turn [successColor] (green) and stop taking input while the app moves on.
  final bool success;
  final Color? successColor;

  /// Widest a cell gets; six cells shrink to fit a small phone.
  static const cellWidth = 56.0;
  static const cellHeight = 60.0;
  static const gap = 12.0;

  @override
  State<OtpBoxes> createState() => _OtpBoxesState();
}

class _OtpBoxesState extends State<OtpBoxes> {
  late final TextEditingController _controller;
  late final FocusNode _focus;

  @override
  void initState() {
    super.initState();
    final initial = widget.initialCode.replaceAll(RegExp(r'\D'), '');
    _controller = TextEditingController(
      text: initial.length > widget.length
          ? initial.substring(0, widget.length)
          : initial,
    );
    _focus = FocusNode()..addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _controller.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _onChanged(String v) {
    setState(() {});
    widget.onChanged?.call(v);
    if (v.length == widget.length) widget.onCompleted(v);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final text = _controller.text;
    final ok = widget.successColor;
    final activeIndex = !widget.success && _focus.hasFocus
        ? (text.length < widget.length ? text.length : widget.length - 1)
        : -1;
    final digitStyle = theme.textTheme.titleLarge!.copyWith(
      fontSize: 22,
      fontWeight: FontWeight.w700,
      color: scheme.onSurface,
      fontFeatures: const [FontFeature.tabularFigures()],
    );

    return AutofillGroup(
      child: Stack(
        children: [
          // The real input: invisible, but it keeps keyboard + autofill. No cursor, no selection UI.
          Positioned.fill(
            child: Opacity(
              opacity: 0,
              child: TextField(
                controller: _controller,
                focusNode: _focus,
                autofocus: widget.autofocus,
                enableInteractiveSelection: false,
                readOnly: widget.success,
                showCursor: false,
                keyboardType: TextInputType.number,
                maxLength: widget.length,
                autofillHints: const [AutofillHints.oneTimeCode],
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                decoration: const InputDecoration(
                  counterText: '',
                  border: InputBorder.none,
                  filled: false,
                ),
                onChanged: _onChanged,
              ),
            ),
          ),
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: widget.success ? null : () => _focus.requestFocus(),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (var i = 0; i < widget.length; i++) ...[
                  if (i > 0) SizedBox(width: widget.length > 4 ? 8 : OtpBoxes.gap),
                  Flexible(
                    child: Container(
                      key: ValueKey('otp-cell-$i'),
                      width: OtpBoxes.cellWidth,
                      height: OtpBoxes.cellHeight,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: widget.success && ok != null ? ok.withValues(alpha: 0.08) : theme.cardColor,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: widget.success && ok != null
                              ? ok
                              : widget.hasError
                                  ? scheme.error
                                  : (i == activeIndex ? scheme.primary : theme.dividerColor),
                          width: widget.success || widget.hasError ? 1.5 : (i == activeIndex ? 2 : 1),
                        ),
                      ),
                      child: Text(
                        i < text.length ? text[i] : '',
                        style: digitStyle,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
