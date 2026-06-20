import 'package:flutter/material.dart';

import '../../theme/app_theme.dart';

/// Compact, low-stress field styling for authentication screens.
class AuthFormField extends StatelessWidget {
  const AuthFormField({
    super.key,
    required this.label,
    this.controller,
    this.focusNode,
    this.obscureText = false,
    this.keyboardType,
    this.textInputAction,
    this.hint,
    this.prefixIcon,
    this.suffixIcon,
    this.onFieldSubmitted,
    this.validator,
    this.autocorrect = true,
    this.enableSuggestions = true,
    this.textCapitalization = TextCapitalization.none,
    this.textDirection,
    this.onChanged,
  });

  final String label;
  final TextEditingController? controller;
  final FocusNode? focusNode;
  final bool obscureText;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final String? hint;
  final Widget? prefixIcon;
  final Widget? suffixIcon;
  final ValueChanged<String>? onFieldSubmitted;
  final FormFieldValidator<String>? validator;
  final bool autocorrect;
  final bool enableSuggestions;
  final TextCapitalization textCapitalization;
  final TextDirection? textDirection;
  final ValueChanged<String>? onChanged;

  static const _fieldRadius = 10.0;
  static const _errorBorder = Color(0xFFFECACA);
  static const _errorText = Color(0xFFB91C1C);

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          label,
          style: Theme.of(context).textTheme.labelMedium?.copyWith(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: AppColors.textSecondary,
                height: 1.2,
              ),
        ),
        const SizedBox(height: 5),
        TextFormField(
          controller: controller,
          focusNode: focusNode,
          obscureText: obscureText,
          keyboardType: keyboardType,
          textInputAction: textInputAction ?? TextInputAction.next,
          textCapitalization: textCapitalization,
          textDirection: textDirection,
          autocorrect: autocorrect,
          enableSuggestions: enableSuggestions,
          scrollPadding: const EdgeInsets.only(bottom: 100),
          onFieldSubmitted: onFieldSubmitted,
          onChanged: onChanged,
          validator: validator,
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                fontSize: 14,
                fontWeight: FontWeight.w500,
                color: AppColors.textPrimary,
                height: 1.25,
              ),
          decoration: InputDecoration(
            hintText: hint,
            prefixIcon: prefixIcon,
            suffixIcon: suffixIcon,
            isDense: true,
            filled: true,
            fillColor: const Color(0xFFFAFBFC),
            contentPadding: EdgeInsets.symmetric(
              horizontal: prefixIcon != null ? 10 : 12,
              vertical: 9,
            ),
            hintStyle: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  fontSize: 14,
                  fontWeight: FontWeight.w400,
                  color: AppColors.textSubtle.withValues(alpha: 0.65),
                ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(_fieldRadius),
              borderSide: const BorderSide(color: AppColors.border, width: 1),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(_fieldRadius),
              borderSide: BorderSide(
                color: AppColors.accentPurple.withValues(alpha: 0.65),
                width: 1.25,
              ),
            ),
            errorMaxLines: 2,
            errorStyle: const TextStyle(
              fontSize: 11,
              height: 1.25,
              fontWeight: FontWeight.w500,
              color: _errorText,
            ),
            errorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(_fieldRadius),
              borderSide: const BorderSide(color: _errorBorder, width: 1),
            ),
            focusedErrorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(_fieldRadius),
              borderSide: BorderSide(
                color: AppColors.error.withValues(alpha: 0.55),
                width: 1.25,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class AuthPasswordField extends StatefulWidget {
  const AuthPasswordField({
    super.key,
    required this.label,
    required this.controller,
    this.textInputAction = TextInputAction.next,
    this.validator,
    this.hint,
  });

  final String label;
  final TextEditingController controller;
  final TextInputAction textInputAction;
  final FormFieldValidator<String>? validator;
  final String? hint;

  @override
  State<AuthPasswordField> createState() => _AuthPasswordFieldState();
}

class _AuthPasswordFieldState extends State<AuthPasswordField> {
  bool _obscure = true;

  @override
  Widget build(BuildContext context) {
    return AuthFormField(
      label: widget.label,
      controller: widget.controller,
      obscureText: _obscure,
      textInputAction: widget.textInputAction,
      hint: widget.hint,
      autocorrect: false,
      enableSuggestions: false,
      validator: widget.validator,
      suffixIcon: IconButton(
        tooltip: _obscure ? 'Show' : 'Hide',
        onPressed: () => setState(() => _obscure = !_obscure),
        icon: Icon(
          _obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined,
          size: 20,
          color: AppColors.textSubtle,
        ),
        padding: EdgeInsets.zero,
        constraints: const BoxConstraints(minWidth: 38, minHeight: 38),
      ),
    );
  }
}

class AuthFormSection extends StatelessWidget {
  const AuthFormSection({
    super.key,
    this.title,
    required this.children,
  });

  final String? title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (title != null) ...[
          Text(
            title!.toUpperCase(),
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  fontSize: 10,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.7,
                  color: AppColors.accentPurple.withValues(alpha: 0.85),
                ),
          ),
          const SizedBox(height: 10),
        ],
        ...children,
      ],
    );
  }
}

class AuthFormFieldGap extends StatelessWidget {
  const AuthFormFieldGap({super.key, this.size = 10});

  final double size;

  @override
  Widget build(BuildContext context) => SizedBox(height: size);
}

class AuthFormSectionGap extends StatelessWidget {
  const AuthFormSectionGap({super.key});

  @override
  Widget build(BuildContext context) => const SizedBox(height: 18);
}
