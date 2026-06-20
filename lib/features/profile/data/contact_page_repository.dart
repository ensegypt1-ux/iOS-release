import 'dart:convert';

import 'package:flutter/services.dart';

import 'contact_page_bundle.dart';

class ContactPageRepository {
  ContactPageRepository._();

  static final _cache = <String, ContactPageBundle>{};

  static String _assetKey(String locale) => locale == 'ar' ? 'ar' : 'en';

  static Future<ContactPageBundle> load(String locale) async {
    final key = _assetKey(locale);
    final cached = _cache[key];
    if (cached != null) return cached;

    final json = await rootBundle.loadString(
      'assets/contact/contact_page_$key.json',
    );
    final bundle =
        ContactPageBundle.fromJson(jsonDecode(json) as Map<String, dynamic>);
    _cache[key] = bundle;
    return bundle;
  }

  static Future<void> preloadAll() async {
    await Future.wait([load('en'), load('ar')]);
  }
}
