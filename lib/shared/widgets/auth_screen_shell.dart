import 'package:flutter/material.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';



import '../../core/network/owner_api_client.dart';

import '../../theme/app_theme.dart';
import 'catalog_responsive.dart';
import 'ensmenu_brand_ui.dart';

import 'ensmenu_logo.dart';

import 'auth_screen_footer.dart';

import 'locale_toggle.dart';



class AuthScreenShell extends ConsumerWidget {

  const AuthScreenShell({

    super.key,

    required this.title,

    this.subtitle,

    required this.child,

    this.showBack = false,

    this.onBack,

    this.logoSize = EnsmenuLogoSize.hero,

    this.dense = false,

    this.showBrandFooter = false,

  });



  final String title;

  final String? subtitle;

  final Widget child;

  final bool showBack;

  final VoidCallback? onBack;

  final EnsmenuLogoSize logoSize;

  final bool dense;

  final bool showBrandFooter;



  @override

  Widget build(BuildContext context, WidgetRef ref) {

    final locale = ref.watch(localeProvider);



    return Directionality(

      textDirection: locale == 'ar' ? TextDirection.rtl : TextDirection.ltr,

      child: EnsmenuBrandBackground(

        child: Scaffold(

          backgroundColor: Colors.transparent,

          appBar: AppBar(

            backgroundColor: Colors.transparent,

            elevation: 0,

            leading: showBack

                ? BackButton(onPressed: onBack ?? () => Navigator.maybePop(context))

                : null,

            actions: const [

              Padding(

                padding: EdgeInsetsDirectional.only(end: AppSpacing.sm),

                child: LocaleToggle(),

              ),

            ],

          ),

          body: SafeArea(

            child: LayoutBuilder(

              builder: (context, constraints) {

                return Column(

                  children: [

                    Expanded(

                      child: SingleChildScrollView(

                        padding: EdgeInsets.fromLTRB(
                          responsiveHorizontalPadding(context),
                          4,
                          responsiveHorizontalPadding(context),
                          showBrandFooter ? 8 : AppSpacing.lg,
                        ),

                        child: Align(

                          alignment: Alignment.topCenter,

                          child: ConstrainedBox(

                            constraints: BoxConstraints(
                              maxWidth: isTabletLayout(context) ? 480 : 440,
                            ),

                            child: Column(

                              crossAxisAlignment: CrossAxisAlignment.stretch,

                              children: [

                                Center(child: EnsmenuLogo(size: logoSize)),

                                SizedBox(

                                  height: dense ? AppSpacing.sm : AppSpacing.lg,

                                ),

                                EnsmenuAuthCard(

                                  padding: EdgeInsets.fromLTRB(

                                    16,

                                    dense ? 14 : 16,

                                    16,

                                    dense ? 12 : 14,

                                  ),

                                  child: Column(

                                    crossAxisAlignment:

                                        CrossAxisAlignment.stretch,

                                    children: [

                                      Text(

                                        title,

                                        style: Theme.of(context)

                                            .textTheme

                                            .headlineMedium

                                            ?.copyWith(

                                              fontSize: dense ? 17 : 18,

                                              fontWeight: FontWeight.w800,

                                              height: 1.2,

                                            ),

                                      ),

                                      if (subtitle != null) ...[

                                        const SizedBox(height: 5),

                                        Text(

                                          subtitle!,

                                          style: Theme.of(context)

                                              .textTheme

                                              .bodyMedium

                                              ?.copyWith(

                                                fontSize: 13,

                                                height: 1.4,

                                                color: AppColors.textSecondary,

                                              ),

                                        ),

                                      ],

                                      SizedBox(

                                        height: dense ? 14 : AppSpacing.md,

                                      ),

                                      child,

                                    ],

                                  ),

                                ),

                              ],

                            ),

                          ),

                        ),

                      ),

                    ),

                    if (showBrandFooter)

                      Padding(

                        padding: EdgeInsets.fromLTRB(

                          AppSpacing.lg,

                          0,

                          AppSpacing.lg,

                          AppSpacing.sm +

                              MediaQuery.viewInsetsOf(context).bottom,

                        ),

                        child: Align(

                          alignment: Alignment.bottomCenter,

                          child: ConstrainedBox(

                            constraints: BoxConstraints(
                              maxWidth: isTabletLayout(context) ? 480 : 440,
                            ),

                            child: AuthScreenFooter(locale: locale),

                          ),

                        ),

                      ),

                  ],

                );

              },

            ),

          ),

        ),

      ),

    );

  }

}


