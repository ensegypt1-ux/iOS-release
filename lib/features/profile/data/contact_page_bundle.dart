class ContactPageLabels {
  const ContactPageLabels({
    required this.phoneUae,
    required this.phoneEgypt,
    required this.email,
    required this.address,
    required this.location,
  });

  final String phoneUae;
  final String phoneEgypt;
  final String email;
  final String address;
  final String location;

  factory ContactPageLabels.fromJson(Map<String, dynamic> json) {
    return ContactPageLabels(
      phoneUae: json['phoneUae'] as String,
      phoneEgypt: json['phoneEgypt'] as String,
      email: json['email'] as String,
      address: json['address'] as String,
      location: json['location'] as String,
    );
  }
}

class ContactPagePhoneTags {
  const ContactPagePhoneTags({
    required this.sales,
    required this.support,
    required this.techSupport,
    required this.whatsappLine,
  });

  final String sales;
  final String support;
  final String techSupport;
  final String whatsappLine;

  factory ContactPagePhoneTags.fromJson(Map<String, dynamic> json) {
    return ContactPagePhoneTags(
      sales: json['sales'] as String,
      support: json['support'] as String,
      techSupport: json['techSupport'] as String,
      whatsappLine: json['whatsappLine'] as String,
    );
  }
}

class ContactPageLinaWhatsapp {
  const ContactPageLinaWhatsapp({
    required this.name,
    required this.subtitle,
    required this.badge,
    required this.aiBadge,
  });

  final String name;
  final String subtitle;
  final String badge;
  final String aiBadge;

  factory ContactPageLinaWhatsapp.fromJson(Map<String, dynamic> json) {
    return ContactPageLinaWhatsapp(
      name: json['name'] as String,
      subtitle: json['subtitle'] as String,
      badge: json['badge'] as String,
      aiBadge: json['aiBadge'] as String,
    );
  }
}

class ContactPageActions {
  const ContactPageActions({
    required this.call,
    required this.whatsapp,
    required this.email,
    required this.visit,
    required this.openInGoogleMaps,
  });

  final String call;
  final String whatsapp;
  final String email;
  final String visit;
  final String openInGoogleMaps;

  factory ContactPageActions.fromJson(Map<String, dynamic> json) {
    return ContactPageActions(
      call: json['call'] as String,
      whatsapp: json['whatsapp'] as String,
      email: json['email'] as String,
      visit: json['visit'] as String,
      openInGoogleMaps: json['openInGoogleMaps'] as String,
    );
  }
}

/// Copy from `Landing.contactPage` + `Landing.footer.location` in ens-menu-main messages.
class ContactPageBundle {
  const ContactPageBundle({
    required this.title,
    required this.eyebrow,
    required this.titleBefore,
    required this.titleHighlight,
    required this.description,
    required this.supportNote,
    required this.whatsappLabel,
    required this.whatsappDescription,
    required this.detailsTitle,
    required this.socialTitle,
    required this.whatsappCta,
    required this.whatsappResponseTime,
    required this.labels,
    required this.phoneTags,
    required this.linaWhatsapp,
    required this.actions,
    required this.footerLocation,
    required this.locationDescription,
    required this.mapsTapHint,
  });

  final String title;
  final String eyebrow;
  final String titleBefore;
  final String titleHighlight;
  final String description;
  final String supportNote;
  final String whatsappLabel;
  final String whatsappDescription;
  final String detailsTitle;
  final String socialTitle;
  final String whatsappCta;
  final String whatsappResponseTime;
  final ContactPageLabels labels;
  final ContactPagePhoneTags phoneTags;
  final ContactPageLinaWhatsapp linaWhatsapp;
  final ContactPageActions actions;
  final String footerLocation;
  final String locationDescription;
  final String mapsTapHint;

  factory ContactPageBundle.fromJson(Map<String, dynamic> json) {
    return ContactPageBundle(
      title: json['title'] as String,
      eyebrow: json['eyebrow'] as String,
      titleBefore: json['titleBefore'] as String,
      titleHighlight: json['titleHighlight'] as String,
      description: json['description'] as String,
      supportNote: json['supportNote'] as String,
      whatsappLabel: json['whatsappLabel'] as String,
      whatsappDescription: json['whatsappDescription'] as String,
      detailsTitle: json['detailsTitle'] as String,
      socialTitle: json['socialTitle'] as String,
      whatsappCta: json['whatsappCta'] as String,
      whatsappResponseTime: json['whatsappResponseTime'] as String,
      labels: ContactPageLabels.fromJson(json['labels'] as Map<String, dynamic>),
      phoneTags:
          ContactPagePhoneTags.fromJson(json['phoneTags'] as Map<String, dynamic>),
      linaWhatsapp: ContactPageLinaWhatsapp.fromJson(
        json['linaWhatsapp'] as Map<String, dynamic>,
      ),
      actions: ContactPageActions.fromJson(json['actions'] as Map<String, dynamic>),
      footerLocation: json['footerLocation'] as String,
      locationDescription: json['locationDescription'] as String,
      mapsTapHint: json['mapsTapHint'] as String,
    );
  }
}
