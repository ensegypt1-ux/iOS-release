import 'package:flutter/material.dart';

import '../data/import_currency_utils.dart';

/// Shared currency dropdown for create menu / settings (ISO code as value).
class MenuCurrencyDropdown extends StatelessWidget {
  const MenuCurrencyDropdown({
    super.key,
    required this.value,
    required this.locale,
    required this.labelText,
    required this.onChanged,
    this.enabled = true,
  });

  /// Selected ISO code (may be an unknown Web currency for graceful display).
  final String value;
  final String locale;
  final String labelText;
  final ValueChanged<String>? onChanged;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final selected = menuCurrencyDropdownValue(value);
    final itemCodes = <String>[
      if (!isKnownMenuCurrency(selected) && selected.isNotEmpty) selected,
      ...kMenuCurrencies,
    ];

    return DropdownButtonFormField<String>(
      // Remount when loaded/selection identity changes (settings async load).
      key: ValueKey<String>('menu-currency-$selected'),
      initialValue: selected,
      decoration: InputDecoration(labelText: labelText),
      items: buildMenuCurrencyDropdownItems(
        locale: locale,
        currentValue: selected,
      ),
      selectedItemBuilder: (context) => [
        for (final code in itemCodes)
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: menuCurrencyLabelWidget(code, locale),
          ),
      ],
      onChanged: enabled && onChanged != null
          ? (v) => onChanged!(menuCurrencyDropdownValue(v))
          : null,
    );
  }
}
