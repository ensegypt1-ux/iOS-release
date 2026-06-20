import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/subscription/subscription_gate.dart';

/// Navigates directly to the subscription/pricing screen (no intermediate modal).
void navigateToProSubscription(
  BuildContext context, {
  required int menuId,
}) {
  context.push('/menus/$menuId/subscription');
}

/// Upgrade CTAs should land on pricing immediately — same as web "view plans" intent.
@Deprecated('Use navigateToProSubscription — upgrade CTAs skip the modal.')
Future<void> showProUpgradeDialog(
  BuildContext context,
  String locale, {
  ProFeatureKey? featureKey,
  int? menuId,
}) async {
  if (menuId != null) {
    navigateToProSubscription(context, menuId: menuId);
  }
}
