import 'package:flutter/material.dart';

/// Root navigator — full-screen routes pushed above the menu shell.
final GlobalKey<NavigatorState> rootNavigatorKey =
    GlobalKey<NavigatorState>(debugLabel: 'rootNavigator');

/// Shell navigator — bottom-tab routes inside [MenuOwnerShell].
final GlobalKey<NavigatorState> shellNavigatorKey =
    GlobalKey<NavigatorState>(debugLabel: 'shellNavigator');
