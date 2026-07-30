import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

/// Navigates directly to the subscription/pricing screen (no intermediate modal).
void navigateToProSubscription(BuildContext context, {required int menuId}) {
  context.push('/menus/$menuId/subscription');
}
