import 'package:flutter/material.dart';

import 'contact_page_bundle.dart';

/// Mirrors `src/modules/Footer/data.ts` and `src/lib/contactConstants.ts`.
const kEnsMenuSupportEmail = 'info@ensmenu.com';
const kEnsMenuWhatsAppDisplay = '+20 150 080 0050';
const kContactWhatsAppPrimaryUrl = 'https://wa.me/201500800050';

const kEnsMenuMapExternalUrl =
    'https://www.google.com/maps/@30.790922,30.979344,119m/data=!3m1!1e3?hl=en&entry=ttu';

enum ContactRowKind { phone, linaWhatsapp }

enum ContactPhoneLabelKey { phoneUae }

enum ContactPhoneTagKey { sales, techSupport }

class ContactPhoneRow {
  const ContactPhoneRow({
    required this.kind,
    this.value = '',
    this.labelKey,
    this.phoneTagKey,
    this.telHref,
    this.whatsappHref,
  });

  final ContactRowKind kind;
  final ContactPhoneLabelKey? labelKey;
  final ContactPhoneTagKey? phoneTagKey;
  final String value;
  final String? telHref;
  final String? whatsappHref;
}

/// Phone + Lina rows shown in the contact details panel (matches web filter).
const kContactPanelPhoneRows = [
  ContactPhoneRow(
    kind: ContactRowKind.phone,
    labelKey: ContactPhoneLabelKey.phoneUae,
    value: '+971586551491',
    telHref: 'tel:+971586551491',
    whatsappHref: 'https://wa.me/971586551491',
  ),
  ContactPhoneRow(
    kind: ContactRowKind.phone,
    phoneTagKey: ContactPhoneTagKey.sales,
    value: '+201500800050',
    telHref: 'tel:+201500800050',
    whatsappHref: 'https://wa.me/201500800050',
  ),
  ContactPhoneRow(kind: ContactRowKind.linaWhatsapp),
  ContactPhoneRow(
    kind: ContactRowKind.phone,
    phoneTagKey: ContactPhoneTagKey.techSupport,
    value: '+201553841793',
    telHref: 'tel:+201553841793',
    whatsappHref: 'https://wa.me/201553841793',
  ),
];

class SocialLinkItem {
  const SocialLinkItem({
    required this.name,
    required this.href,
    required this.icon,
  });

  final String name;
  final String href;
  final IconData icon;
}

/// Mirrors `getSocialLinks()` in Footer/data.ts.
const kContactSocialLinks = [
  SocialLinkItem(
    name: 'Instagram',
    href: 'https://www.instagram.com/ens.menu',
    icon: Icons.camera_alt_outlined,
  ),
  SocialLinkItem(
    name: 'Facebook',
    href: 'https://www.facebook.com/Ensmenu/',
    icon: Icons.facebook_outlined,
  ),
  SocialLinkItem(
    name: 'TikTok',
    href: 'https://www.tiktok.com/@ensmenu6?_r=1&_t=ZS-96PDguGCcBk',
    icon: Icons.music_note_outlined,
  ),
  SocialLinkItem(
    name: 'WhatsApp',
    href: 'https://wa.me/201500800050',
    icon: Icons.chat_rounded,
  ),
  SocialLinkItem(
    name: 'Youtube',
    href: 'https://www.youtube.com/@EnsMENU',
    icon: Icons.play_circle_outline_rounded,
  ),
];

String phoneRowLabel(ContactPageBundle bundle, ContactPhoneRow row) {
  if (row.labelKey == ContactPhoneLabelKey.phoneUae) {
    return bundle.labels.phoneUae;
  }
  if (row.phoneTagKey == ContactPhoneTagKey.sales) {
    return bundle.phoneTags.sales;
  }
  if (row.phoneTagKey == ContactPhoneTagKey.techSupport) {
    return bundle.phoneTags.techSupport;
  }
  return row.value;
}
