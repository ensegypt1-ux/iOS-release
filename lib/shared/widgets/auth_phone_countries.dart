import 'package:intl_phone_field/countries.dart';

/// GCC + Egypt first — matches ENSMENU primary markets.
const List<String> kAuthPhonePriorityCountryCodes = [
  'EG', // Egypt
  'AE', // UAE
  'SA', // Saudi Arabia
  'QA', // Qatar
  'KW', // Kuwait
];

/// Full country list with priority markets pinned to the top of the picker.
List<Country> get authPhoneCountries {
  final byCode = {for (final country in countries) country.code: country};
  final prioritySet = kAuthPhonePriorityCountryCodes.toSet();

  final prioritized = [
    for (final code in kAuthPhonePriorityCountryCodes)
      if (byCode.containsKey(code)) byCode[code]!,
  ];

  final rest = countries.where((c) => !prioritySet.contains(c.code));

  return [...prioritized, ...rest];
}
