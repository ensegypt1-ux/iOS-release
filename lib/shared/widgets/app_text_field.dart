import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/utils/english_field_validation.dart';
import '../../theme/app_theme.dart';

class AppTextFormField extends StatefulWidget {
  const AppTextFormField({
    super.key,
    required this.label,
    this.controller,
    this.focusNode,
    this.fieldKey,
    this.obscureText = false,
    this.keyboardType,
    this.textInputAction,
    this.hint,
    this.maxLines = 1,
    this.inputFormatters,
    this.autofocus = false,
    this.required = false,
    this.prefixIcon,
    this.suffixIcon,
    this.onFieldSubmitted,
    this.validator,
    this.autocorrect = true,
    this.enableSuggestions = true,
    this.textCapitalization = TextCapitalization.none,
    this.readOnly = false,
    this.minLines = 1,
    this.maxLength,
    this.onChanged,
    this.errorText,
    this.helperText,
    this.textDirection,
    this.textAlign,
    this.suffixText,
    this.showWarningBorder = false,
    this.englishOnly = false,
    this.englishInvalidMessage,
    this.englishHelperText,
  });

  final String label;
  final TextEditingController? controller;
  final FocusNode? focusNode;
  final GlobalKey<FormFieldState<String>>? fieldKey;
  final bool obscureText;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final String? hint;
  final int maxLines;
  final List<TextInputFormatter>? inputFormatters;
  final bool autofocus;
  final bool required;
  final Widget? prefixIcon;
  final Widget? suffixIcon;
  final ValueChanged<String>? onFieldSubmitted;
  final FormFieldValidator<String>? validator;
  final bool autocorrect;
  final bool enableSuggestions;
  final TextCapitalization textCapitalization;
  final bool readOnly;
  final int minLines;
  final int? maxLength;
  final ValueChanged<String>? onChanged;
  final String? errorText;
  final String? helperText;
  final TextDirection? textDirection;
  final TextAlign? textAlign;
  final String? suffixText;
  final bool showWarningBorder;
  final bool englishOnly;
  final String? englishInvalidMessage;
  final String? englishHelperText;

  @override
  State<AppTextFormField> createState() => _AppTextFormFieldState();
}

class _AppTextFormFieldState extends State<AppTextFormField> {
  bool _touched = false;

  @override
  void initState() {
    super.initState();
    final initial = widget.controller?.text ?? '';
    if (widget.englishOnly &&
        initial.isNotEmpty &&
        !isValidEnglishFieldContent(initial)) {
      _touched = true;
    }
  }

  FormFieldValidator<String>? get _effectiveValidator {
    if (!widget.englishOnly) return widget.validator;
    return composeEnglishFieldValidator(
      invalidMessage: widget.englishInvalidMessage ?? 'Invalid English field',
      required: widget.required,
      additional: widget.validator,
    );
  }

  String? get _liveEnglishError {
    if (!widget.englishOnly || !_touched) return null;
    return validateEnglishField(
      widget.controller?.text,
      required: widget.required,
      invalidMessage: widget.englishInvalidMessage ?? '',
    );
  }

  String? get _effectiveErrorText => widget.errorText ?? _liveEnglishError;

  bool get _validatorHasError =>
      widget.fieldKey?.currentState?.hasError ?? false;

  bool get _hasError =>
      (_effectiveErrorText != null && _effectiveErrorText!.isNotEmpty) ||
      _validatorHasError;

  String? get _fieldHelperText {
    if (_hasError) return null;
    if (widget.helperText != null && widget.helperText!.isNotEmpty) {
      return widget.helperText;
    }
    if (widget.englishOnly &&
        widget.englishHelperText != null &&
        widget.englishHelperText!.isNotEmpty) {
      return widget.englishHelperText;
    }
    return null;
  }

  void _handleChanged(String value) {
    if (!_touched) {
      setState(() => _touched = true);
    } else if (widget.englishOnly) {
      setState(() {});
    }
    widget.onChanged?.call(value);
  }

  @override
  Widget build(BuildContext context) {
    final isMultiline = widget.maxLines > 1;
    final showErrorBorder = _hasError;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                widget.label,
                style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                  color: AppColors.textPrimary,
                  fontWeight: FontWeight.w600,
                  fontSize: 13,
                ),
              ),
            ),
            if (widget.required)
              Text(
                '*',
                style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                  color: AppColors.accentPurple,
                  fontWeight: FontWeight.w700,
                  fontSize: 13,
                ),
              ),
          ],
        ),
        const SizedBox(height: 6),
        TextFormField(
          key: widget.fieldKey,
          controller: widget.controller,
          focusNode: widget.focusNode,
          autofocus: widget.autofocus,
          readOnly: widget.readOnly,
          obscureText: widget.obscureText,
          keyboardType:
              widget.keyboardType ??
              (isMultiline ? TextInputType.multiline : null),
          textInputAction:
              widget.textInputAction ??
              (isMultiline ? TextInputAction.newline : TextInputAction.done),
          textCapitalization: widget.textCapitalization,
          textDirection: widget.englishOnly
              ? TextDirection.ltr
              : widget.textDirection,
          textAlign: widget.englishOnly
              ? TextAlign.start
              : (widget.textAlign ?? TextAlign.start),
          autocorrect: widget.englishOnly ? false : widget.autocorrect,
          enableSuggestions: widget.englishOnly
              ? false
              : widget.enableSuggestions,
          scrollPadding: EdgeInsets.only(
            bottom: 80 + MediaQuery.viewInsetsOf(context).bottom,
          ),
          minLines: isMultiline ? widget.minLines : 1,
          maxLines: widget.maxLines,
          maxLength: widget.maxLength,
          inputFormatters: widget.inputFormatters,
          onFieldSubmitted: isMultiline ? null : widget.onFieldSubmitted,
          onChanged: _handleChanged,
          validator: _effectiveValidator,
          style: Theme.of(context).textTheme.bodyLarge?.copyWith(
            color: AppColors.textPrimary,
            fontSize: 14,
            fontWeight: FontWeight.w500,
          ),
          decoration: InputDecoration(
            hintText: widget.hint,
            prefixIcon: widget.prefixIcon,
            suffixIcon: widget.suffixIcon,
            suffixText: widget.suffixText,
            suffixStyle: Theme.of(context).textTheme.bodySmall?.copyWith(
              fontSize: 10,
              fontWeight: FontWeight.w600,
              color: AppColors.textSubtle,
            ),
            errorText: _effectiveErrorText,
            helperText: _fieldHelperText,
            helperStyle: Theme.of(context).textTheme.bodySmall?.copyWith(
              fontSize: 11,
              fontWeight: FontWeight.w500,
              color: AppColors.textSubtle,
              height: 1.25,
            ),
            helperMaxLines: 4,
            filled: true,
            fillColor: AppColors.background,
            isDense: true,
            contentPadding: EdgeInsets.symmetric(
              horizontal: widget.prefixIcon != null
                  ? AppSpacing.sm
                  : AppSpacing.md,
              vertical: isMultiline ? AppSpacing.sm : 10,
            ),
            hintStyle: Theme.of(context).textTheme.bodyLarge?.copyWith(
              fontSize: 14,
              fontWeight: FontWeight.w400,
              color: AppColors.textSubtle.withValues(alpha: 0.68),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(AppRadii.input),
              borderSide: BorderSide(
                color: showErrorBorder
                    ? AppColors.error.withValues(alpha: 0.75)
                    : widget.showWarningBorder
                    ? const Color(0xFFFBBF24)
                    : AppColors.borderStrong,
              ),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(AppRadii.input),
              borderSide: BorderSide(
                color: showErrorBorder
                    ? AppColors.error
                    : AppColors.accentPurple,
                width: 1.5,
              ),
            ),
            errorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(AppRadii.input),
              borderSide: const BorderSide(color: AppColors.error, width: 1.2),
            ),
            focusedErrorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(AppRadii.input),
              borderSide: const BorderSide(color: AppColors.error, width: 1.5),
            ),
            errorStyle: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: AppColors.error,
              fontSize: 12,
              fontWeight: FontWeight.w500,
              height: 1.25,
            ),
            errorMaxLines: 4,
          ),
        ),
      ],
    );
  }
}
