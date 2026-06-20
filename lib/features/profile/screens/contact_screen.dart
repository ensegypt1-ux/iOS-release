import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/owner_api_client.dart';
import '../../../shared/widgets/locale_toggle.dart';
import '../../../shared/widgets/nested_screen_app_bar.dart';
import '../../../theme/app_theme.dart';
import '../data/contact_page_repository.dart';
import '../widgets/contact_page_view.dart';

class ContactScreen extends ConsumerWidget {
  const ContactScreen({super.key, required this.fallbackRoute});

  final String fallbackRoute;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final locale = ref.watch(localeProvider);
    final isRtl = locale == 'ar';

    return Directionality(
      textDirection: isRtl ? TextDirection.rtl : TextDirection.ltr,
      child: FutureBuilder(
        key: ValueKey<String>('contact-$locale'),
        future: ContactPageRepository.load(locale),
        builder: (context, snapshot) {
          final bundle = snapshot.data;

          return Scaffold(
            backgroundColor: AppColors.pageBackground,
            appBar: NestedScreenAppBar(
              backgroundColor: AppColors.background,
              fallbackRoute: fallbackRoute,
              title: Text(
                bundle?.title ?? (isRtl ? 'تواصل معنا' : 'Contact Us'),
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                      fontSize: 16,
                    ),
              ),
              actions: const [
                Padding(
                  padding: EdgeInsetsDirectional.only(end: AppSpacing.sm),
                  child: LocaleToggle(compact: true),
                ),
              ],
            ),
            body: snapshot.hasError
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(AppSpacing.xl),
                      child: Text(
                        snapshot.error.toString(),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  )
                : bundle == null
                    ? const SizedBox.shrink()
                    : ContactPageView(bundle: bundle),
          );
        },
      ),
    );
  }
}
