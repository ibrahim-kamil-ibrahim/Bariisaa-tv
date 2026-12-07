import 'package:flutter/material.dart';
import 'package:naik_mobile/core/theme/kids_brand.dart';
import 'package:naik_mobile/shared/styles.dart';

/// ─────────────────────────────────────────────────────────────
///  KidsInput — Figma brand spec input field
///
///  Label above (Nunito w800 13, charcoal), field h56, white fill,
///  2px line border (focus: sunny, error: red), r20, padding 16,
///  leading icon 20, text Nunito w600 16 navy, placeholder silver,
///  cursor sunny.
/// ─────────────────────────────────────────────────────────────
class KidsInput extends StatefulWidget {
  const KidsInput({
    super.key,
    required this.label,
    this.controller,
    this.hintText,
    this.leadingIcon,
    this.obscureText = false,
    this.keyboardType = TextInputType.text,
    this.onChanged,
    this.errorText,
    this.enabled = true,
    this.readOnly = false,
  });

  final String label;
  final TextEditingController? controller;
  final String? hintText;
  final Widget? leadingIcon;
  final bool obscureText;
  final TextInputType keyboardType;
  final ValueChanged<String>? onChanged;
  final String? errorText;
  final bool enabled;
  final bool readOnly;

  @override
  State<KidsInput> createState() => _KidsInputState();
}

class _KidsInputState extends State<KidsInput> {
  late final FocusNode _focusNode = FocusNode();
  bool _hasFocus = false;

  @override
  void initState() {
    super.initState();
    _focusNode.addListener(() {
      setState(() => _hasFocus = _focusNode.hasFocus);
    });
  }

  @override
  void dispose() {
    _focusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final hasError = widget.errorText != null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Label
        Padding(
          padding: const EdgeInsets.only(bottom: 6),
          child: Text(
            widget.label,
            style: AppStyles.nunito(
              fontSize: KidsBrand.label,
              fontWeight: FontWeight.w800,
              color: KidsBrand.charcoal,
            ),
          ),
        ),
        // Field
        Container(
          height: KidsBrand.inputHeight,
          decoration: BoxDecoration(
            color: KidsBrand.white,
            borderRadius: BorderRadius.circular(KidsBrand.radiusInput),
            border: Border.all(
              color: hasError
                  ? KidsBrand.red
                  : (_hasFocus ? KidsBrand.sunny : KidsBrand.line),
              width: 2,
            ),
          ),
          child: Row(
            children: [
              if (widget.leadingIcon != null) ...[
                Padding(
                  padding: const EdgeInsets.only(left: 16),
                  child: widget.leadingIcon!,
                ),
              ],
              Expanded(
                child: TextField(
                  controller: widget.controller,
                  focusNode: _focusNode,
                  obscureText: widget.obscureText,
                  keyboardType: widget.keyboardType,
                  enabled: widget.enabled,
                  readOnly: widget.readOnly,
                  onChanged: widget.onChanged,
                  style: AppStyles.nunito(
                    fontSize: KidsBrand.body,
                    fontWeight: FontWeight.w600,
                    color: KidsBrand.navy,
                  ),
                  decoration: InputDecoration(
                    hintText: widget.hintText,
                    hintStyle: AppStyles.nunito(
                      fontSize: KidsBrand.body,
                      fontWeight: FontWeight.w600,
                      color: KidsBrand.silver,
                    ),
                    border: InputBorder.none,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 14,
                    ),
                    isDense: true,
                  ),
                  cursorColor: KidsBrand.sunny,
                ),
              ),
            ],
          ),
        ),
        if (hasError) ...[
          const SizedBox(height: 4),
          Text(
            widget.errorText!,
            style: AppStyles.nunito(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: KidsBrand.red,
            ),
          ),
        ],
      ],
    );
  }
}
