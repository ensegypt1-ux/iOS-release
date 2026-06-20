import 'dart:async';

import 'package:flutter/material.dart';
import 'package:intl_phone_field/intl_phone_field.dart';
import 'package:intl_phone_field/phone_number.dart';

import '../../core/utils/validators.dart';
import '../../theme/app_theme.dart';
import 'auth_phone_countries.dart';

/// Phone field matching web `CustomInput` type="tel" (`react-phone-number-input`).
///
/// - Default country: EG
/// - Value: E.164 (`+201234567890`)
/// - Validation: `/^\+?[0-9]{8,15}$/`
class AuthPhoneField extends StatefulWidget {
  const AuthPhoneField({
    super.key,
    required this.label,
    required this.locale,
    required this.onChanged,
    this.checkAvailable,
    this.phoneRequiredMsg,
    this.phoneInvalidMsg,
    this.phoneAlreadyInUseMsg,
    this.checkingAvailabilityMsg,
  });

  final String label;
  final String locale;
  final ValueChanged<String> onChanged;
  final Future<bool> Function(String phone)? checkAvailable;
  final String? phoneRequiredMsg;
  final String? phoneInvalidMsg;
  final String? phoneAlreadyInUseMsg;
  final String? checkingAvailabilityMsg;

  @override
  State<AuthPhoneField> createState() => AuthPhoneFieldState();
}

class AuthPhoneFieldState extends State<AuthPhoneField> {
  static const _fieldRadius = 10.0;
  static const _errorBorder = Color(0xFFFECACA);
  static const _errorText = Color(0xFFB91C1C);

  String _e164 = '';
  Timer? _debounce;
  bool _checking = false;
  String? _availabilityError;
  String? _lastCheckedPhone;

  @override
  void dispose() {
    _debounce?.cancel();
    super.dispose();
  }

  String? _validatePhone(PhoneNumber? phone) {
    final complete = phone?.completeNumber ?? _e164;
    final syncError = validatePhone(
      complete,
      requiredMsg: widget.phoneRequiredMsg ?? 'Required',
      invalidMsg: widget.phoneInvalidMsg ?? 'Invalid',
    );
    if (syncError != null) return syncError;
    return _availabilityError;
  }

  void _scheduleAvailabilityCheck(String phone) {
    final checker = widget.checkAvailable;
    if (checker == null) return;

    _debounce?.cancel();
    if (!RegExp(r'^\+?[0-9]{8,15}$').hasMatch(phone)) {
      if (_checking) setState(() => _checking = false);
      return;
    }
    if (_lastCheckedPhone == phone) {
      if (_checking) setState(() => _checking = false);
      return;
    }

    setState(() => _checking = true);
    _debounce = Timer(const Duration(milliseconds: 400), () async {
      try {
        final available = await checker(phone);
        if (!mounted) return;
        setState(() {
          _checking = false;
          if (available) {
            _lastCheckedPhone = phone;
            _availabilityError = null;
          } else {
            _availabilityError = widget.phoneAlreadyInUseMsg;
          }
        });
        Form.of(context).validate();
      } catch (_) {
        if (mounted) setState(() => _checking = false);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          widget.label,
          style: Theme.of(context).textTheme.labelMedium?.copyWith(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: AppColors.textSecondary,
                height: 1.2,
              ),
        ),
        const SizedBox(height: 5),
        Directionality(
          textDirection: TextDirection.ltr,
          child: IntlPhoneField(
            initialCountryCode: 'EG',
            countries: authPhoneCountries,
            languageCode: widget.locale,
            disableLengthCheck: true,
            invalidNumberMessage: widget.phoneInvalidMsg,
            decoration: InputDecoration(
              isDense: true,
              filled: true,
              fillColor: const Color(0xFFFAFBFC),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 10,
                vertical: 9,
              ),
              hintText: '123-456-7890',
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
              errorMaxLines: 2,
              errorStyle: const TextStyle(
                fontSize: 11,
                height: 1.25,
                fontWeight: FontWeight.w500,
                color: _errorText,
              ),
              suffixIcon: _checking
                  ? Padding(
                      padding: const EdgeInsets.all(12),
                      child: SizedBox(
                        width: 14,
                        height: 14,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: AppColors.accentPurple.withValues(alpha: 0.8),
                        ),
                      ),
                    )
                  : null,
            ),
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  color: AppColors.textPrimary,
                  height: 1.25,
                ),
            dropdownTextStyle: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                ),
            flagsButtonPadding: const EdgeInsets.only(left: 8, right: 4),
            dropdownIcon: const Icon(
              Icons.keyboard_arrow_down_rounded,
              size: 18,
              color: AppColors.textSecondary,
            ),
            validator: _validatePhone,
            onChanged: (phone) {
              final complete = phone.completeNumber;
              setState(() {
                _e164 = complete;
                _availabilityError = null;
              });
              widget.onChanged(complete);
              _scheduleAvailabilityCheck(complete);
            },
          ),
        ),
        if (_checking && widget.checkingAvailabilityMsg != null) ...[
          const SizedBox(height: 4),
          Text(
            widget.checkingAvailabilityMsg!,
            style: TextStyle(
              fontSize: 11,
              color: AppColors.textSecondary.withValues(alpha: 0.9),
            ),
          ),
        ],
      ],
    );
  }
}
