import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class Input extends StatelessWidget {
  const Input({
    super.key,
    this.controller,
    this.focusNode,
    this.initialValue,
    this.labelText,
    this.hintText,
    this.prefixIcon,
    this.suffixIcon,
    this.validator,
    this.onChanged,
    this.onFieldSubmitted,
    this.onTap,
    this.keyboardType,
    this.textCapitalization = TextCapitalization.none,
    this.textInputAction,
    this.inputFormatters,
    this.autofillHints,
    this.maxLines = 1,
    this.minLines,
    this.maxLength,
    this.style,
    this.textAlign = TextAlign.start,
    this.enabled = true,
    this.autocorrect = true,
    this.obscureText = false,
    this.readOnly = false,
    this.fillColor = const Color(0x66FFFFFF),
    this.borderColor = const Color(0x6600B8D3),
    this.focusedBorderColor = const Color(0xCC00B8D3),
    this.errorBorderColor = const Color(0xFFFF699E),
    this.contentPadding =
        const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
    this.borderRadius = 36,
    this.labelStyle = 
        const TextStyle(color: Color(0xCC00B8D3), fontSize: 18),
    this.floatingLabelStyle = const TextStyle(color: Color(0xFFFF699E), fontSize: 20),
    this.hintStyle = const TextStyle(color: Color(0xCC00B8D3)),
  }) : assert(
          controller == null || initialValue == null,
          'Cannot provide both a controller and an initialValue.',
        );

  final TextEditingController? controller;
  final FocusNode? focusNode;
  final String? initialValue;
  final String? labelText;
  final String? hintText;
  final Widget? prefixIcon;
  final Widget? suffixIcon;
  final FormFieldValidator<String>? validator;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onFieldSubmitted;
  final VoidCallback? onTap;
  final TextInputType? keyboardType;
  final TextCapitalization textCapitalization;
  final TextInputAction? textInputAction;
  final List<TextInputFormatter>? inputFormatters;
  final Iterable<String>? autofillHints;
  final int? maxLines;
  final int? minLines;
  final int? maxLength;
  final TextStyle? style;
  final TextAlign textAlign;
  final bool enabled;
  final bool autocorrect;
  final bool obscureText;
  final bool readOnly;
  final Color fillColor;
  final Color borderColor;
  final Color? focusedBorderColor;
  final Color errorBorderColor;
  final EdgeInsetsGeometry contentPadding;
  final double borderRadius;
  final TextStyle? labelStyle;
  final TextStyle? floatingLabelStyle;
  final TextStyle? hintStyle;

  OutlineInputBorder _border(Color color) {
    return OutlineInputBorder(
      borderRadius: BorderRadius.circular(borderRadius),
      borderSide: BorderSide(color: color),
    );
  }

  @override
  Widget build(BuildContext context) {
    final InputDecoration decoration = InputDecoration(
      labelText: labelText,
      labelStyle: labelStyle,
      alignLabelWithHint: true,
      floatingLabelStyle: floatingLabelStyle,
      hintText: hintText,
      hintStyle: hintStyle,
      filled: true,
      fillColor: fillColor,
      contentPadding: contentPadding,
      border: _border(borderColor),
      enabledBorder: _border(borderColor),
      disabledBorder: _border(borderColor.withOpacity(0.4)),
      focusedBorder: _border(focusedBorderColor ?? borderColor),
      errorBorder: _border(errorBorderColor),
      focusedErrorBorder: _border(errorBorderColor),
      prefixIcon: prefixIcon,
      suffixIcon: suffixIcon,
    );

    return TextFormField(
      controller: controller,
      focusNode: focusNode,
      initialValue: initialValue,
      onChanged: onChanged,
      onFieldSubmitted: onFieldSubmitted,
      onTap: onTap,
      validator: validator,
      keyboardType: keyboardType,
      textCapitalization: textCapitalization,
      textInputAction: textInputAction,
      inputFormatters: inputFormatters,
      autofillHints: autofillHints,
      maxLines: obscureText ? 1 : maxLines,
      minLines: obscureText ? 1 : minLines,
      maxLength: maxLength,
      style: style ?? const TextStyle(color: Color(0xCC00B8D3), fontSize: 20),
      textAlign: textAlign,
      enabled: enabled,
      autocorrect: autocorrect,
      obscureText: obscureText,
      readOnly: readOnly,
      decoration: decoration,
    );
  }
}
