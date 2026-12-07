import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/format.dart';
import '../../core/theme.dart';

class FieldLabel extends StatelessWidget {
  const FieldLabel(this.label, {super.key, this.trailing});

  final String label;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 8),
      child: Row(
        children: [
          Expanded(child: Text(label.toUpperCase(), style: AppText.label)),
          ?trailing,
        ],
      ),
    );
  }
}

class GlassField extends StatefulWidget {
  const GlassField({
    super.key,
    this.controller,
    this.label,
    this.hint,
    this.icon,
    this.obscure = false,
    this.keyboardType,
    this.textInputAction,
    this.autofillHints,
    this.onChanged,
    this.onSubmitted,
    this.prefixText,
    this.suffix,
    this.maxLines = 1,
    this.minLines,
    this.enabled = true,
    this.autofocus = false,
    this.focusNode,
    this.inputFormatters,
    this.textCapitalization = TextCapitalization.none,
    this.fieldKey,
  });

  final TextEditingController? controller;
  final String? label;
  final String? hint;
  final IconData? icon;
  final bool obscure;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final Iterable<String>? autofillHints;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final String? prefixText;
  final Widget? suffix;
  final int maxLines;
  final int? minLines;
  final bool enabled;
  final bool autofocus;
  final FocusNode? focusNode;
  final List<TextInputFormatter>? inputFormatters;
  final TextCapitalization textCapitalization;
  final Key? fieldKey;

  @override
  State<GlassField> createState() => _GlassFieldState();
}

class _GlassFieldState extends State<GlassField> {
  bool _hidden = true;

  @override
  Widget build(BuildContext context) {
    final field = TextField(
      key: widget.fieldKey,
      controller: widget.controller,
      obscureText: widget.obscure && _hidden,
      enableSuggestions: !widget.obscure,
      autocorrect: !widget.obscure,
      keyboardType: widget.keyboardType,
      textInputAction: widget.textInputAction,
      autofillHints: widget.autofillHints,
      onChanged: widget.onChanged,
      onSubmitted: widget.onSubmitted,
      onTapOutside: (_) => FocusScope.of(context).unfocus(),
      enabled: widget.enabled,
      autofocus: widget.autofocus,
      focusNode: widget.focusNode,
      inputFormatters: widget.inputFormatters,
      textCapitalization: widget.textCapitalization,
      minLines: widget.minLines,
      maxLines: widget.obscure ? 1 : widget.maxLines,
      style: const TextStyle(
        fontSize: 15,
        fontWeight: FontWeight.w600,
        color: AppColors.ink,
      ),
      cursorColor: AppColors.mint,
      decoration: InputDecoration(
        hintText: widget.hint,
        hintStyle: const TextStyle(
          color: AppColors.inkFaint,
          fontWeight: FontWeight.w500,
          fontSize: 14.5,
        ),
        prefixIcon: widget.icon == null
            ? null
            : Padding(
                padding: const EdgeInsets.only(left: 14, right: 10),
                child: Icon(widget.icon, size: 19, color: AppColors.inkDim),
              ),
        prefixIconConstraints: const BoxConstraints(minWidth: 0, minHeight: 0),
        prefixText: widget.prefixText,
        prefixStyle: const TextStyle(
          color: AppColors.inkDim,
          fontSize: 15,
          fontWeight: FontWeight.w700,
        ),
        suffixIcon: widget.obscure
            ? IconButton(
                onPressed: () => setState(() => _hidden = !_hidden),
                icon: Icon(
                  _hidden
                      ? Icons.visibility_off_rounded
                      : Icons.visibility_rounded,
                  size: 18,
                  color: AppColors.inkDim,
                ),
              )
            : widget.suffix,
        filled: true,
        fillColor: Colors.white.withValues(alpha: 0.045),
        contentPadding: EdgeInsets.symmetric(
          horizontal: widget.icon != null ? 4 : 16,
          vertical: widget.maxLines > 1 ? 14 : 17,
        ),
        border: _border(Colors.white.withValues(alpha: 0.09)),
        enabledBorder: _border(Colors.white.withValues(alpha: 0.09)),
        focusedBorder: _border(
          AppColors.mint.withValues(alpha: 0.42),
          width: 1.4,
        ),
        disabledBorder: _border(Colors.white.withValues(alpha: 0.05)),
      ),
    );

    if (widget.label == null) return field;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [FieldLabel(widget.label!), field],
    );
  }

  OutlineInputBorder _border(Color color, {double width = 1}) {
    return OutlineInputBorder(
      borderRadius: BorderRadius.circular(16),
      borderSide: BorderSide(color: color, width: width),
    );
  }
}

/// Big, centred amount input used on the add-expense screen.
class AmountField extends StatelessWidget {
  const AmountField({
    super.key,
    required this.controller,
    required this.currency,
    this.onChanged,
    this.autofocus = true,
    this.fontSize = 52,
  });

  final TextEditingController controller;
  final String currency;
  final ValueChanged<String>? onChanged;
  final bool autofocus;
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        // Reserve room for the currency symbol + gap, then let the field
        // shrink on narrow phones instead of overflowing the row.
        final symbolWidth = fontSize * 0.62 + 6;
        final fieldMax = (constraints.maxWidth - symbolWidth - 2).clamp(
          110.0,
          300.0,
        );
        final fieldMin = fieldMax < 90 ? fieldMax : 90.0;
        return Row(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                currencySymbol(currency),
                style: TextStyle(
                  fontFamily: 'Sora',
                  fontSize: fontSize * 0.56,
                  fontWeight: FontWeight.w500,
                  color: AppColors.inkDim,
                  height: 1,
                ),
              ),
            ),
            const SizedBox(width: 6),
            Flexible(
              child: IntrinsicWidth(
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    minWidth: fieldMin,
                    maxWidth: fieldMax,
                  ),
                  child: TextField(
                    controller: controller,
                    autofocus: autofocus,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    textAlign: TextAlign.center,
                    onChanged: onChanged,
                    onTapOutside: (_) => FocusScope.of(context).unfocus(),
                    cursorColor: AppColors.mint,
                    inputFormatters: [
                      TextInputFormatter.withFunction((oldValue, newValue) {
                        final text = sanitizeAmountInput(newValue.text);
                        return TextEditingValue(
                          text: text,
                          selection: TextSelection.collapsed(
                            offset: text.length,
                          ),
                        );
                      }),
                    ],
                    style: TextStyle(
                      fontFamily: 'Sora',
                      fontSize: fontSize,
                      fontWeight: FontWeight.w600,
                      letterSpacing: -2,
                      color: AppColors.ink,
                      height: 1.1,
                    ),
                    decoration: const InputDecoration(
                      hintText: '0',
                      hintStyle: TextStyle(
                        fontFamily: 'Sora',
                        fontSize: 52,
                        fontWeight: FontWeight.w600,
                        letterSpacing: -2,
                        color: Color(0x335E6B80),
                      ),
                      border: InputBorder.none,
                      isDense: true,
                      contentPadding: EdgeInsets.zero,
                    ),
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class GlassSearchBar extends StatelessWidget {
  const GlassSearchBar({
    super.key,
    required this.controller,
    this.hint = 'Search expenses',
    this.onChanged,
    this.onClear,
    this.autofocus = false,
  });

  final TextEditingController controller;
  final String hint;
  final ValueChanged<String>? onChanged;
  final VoidCallback? onClear;
  final bool autofocus;

  @override
  Widget build(BuildContext context) {
    return GlassField(
      controller: controller,
      hint: hint,
      icon: Icons.search_rounded,
      autofocus: autofocus,
      textInputAction: TextInputAction.search,
      onChanged: onChanged,
      suffix: IconButton(
        onPressed: () {
          controller.clear();
          onClear?.call();
        },
        icon: const Icon(
          Icons.close_rounded,
          size: 18,
          color: AppColors.inkDim,
        ),
      ),
    );
  }
}
