import 'package:flutter/material.dart';

import '../../theme/app_theme.dart';

enum EnsmenuNotificationType { success, error, warning, info }

/// Registers extra bottom space (sticky save bar, shell nav, etc.) so
/// notifications stay above fixed controls.
class EnsmenuNotificationInsets extends InheritedWidget {
  const EnsmenuNotificationInsets({
    super.key,
    required this.bottomReserved,
    required super.child,
  });

  final double bottomReserved;

  static EnsmenuNotificationInsets? maybeOf(BuildContext context) {
    return context
        .dependOnInheritedWidgetOfExactType<EnsmenuNotificationInsets>();
  }

  static double bottomOf(BuildContext context) {
    return maybeOf(context)?.bottomReserved ?? 0;
  }

  @override
  bool updateShouldNotify(EnsmenuNotificationInsets oldWidget) {
    return oldWidget.bottomReserved != bottomReserved;
  }
}

/// Shared in-app toast aligned with ENSMENU design language.
abstract final class EnsmenuNotification {
  static _EnsmenuNotificationOverlayState? _activeState;

  static void hide() {
    _activeState?.dismiss(immediately: true);
  }

  static void show(
    BuildContext context, {
    required String message,
    EnsmenuNotificationType type = EnsmenuNotificationType.success,
    Duration duration = const Duration(milliseconds: 3200),
  }) {
    if (message.trim().isEmpty) return;

    hide();

    final overlay = Overlay.maybeOf(context, rootOverlay: true);
    if (overlay == null) return;

    late OverlayEntry entry;
    entry = OverlayEntry(
      builder: (ctx) => _EnsmenuNotificationOverlay(
        message: message.trim(),
        type: type,
        duration: duration,
        bottomOffset: _resolveBottomOffset(ctx),
        textDirection: Directionality.of(ctx),
        onDismiss: () {
          _activeState = null;
          entry.remove();
        },
        onReady: (state) {
          _activeState = state;
          state.start(duration);
        },
      ),
    );

    overlay.insert(entry);
  }

  static void success(BuildContext context, String message) {
    show(context, message: message, type: EnsmenuNotificationType.success);
  }

  static void error(
    BuildContext context,
    String message, {
    Duration duration = const Duration(milliseconds: 4200),
  }) {
    show(
      context,
      message: message,
      type: EnsmenuNotificationType.error,
      duration: duration,
    );
  }

  static void warning(BuildContext context, String message) {
    show(context, message: message, type: EnsmenuNotificationType.warning);
  }

  static void info(BuildContext context, String message) {
    show(context, message: message, type: EnsmenuNotificationType.info);
  }

  static double _resolveBottomOffset(BuildContext context) {
    final safeBottom = MediaQuery.paddingOf(context).bottom;
    final reserved = EnsmenuNotificationInsets.bottomOf(context);
    return safeBottom + reserved + AppSpacing.md;
  }
}

class _EnsmenuNotificationOverlay extends StatefulWidget {
  const _EnsmenuNotificationOverlay({
    required this.message,
    required this.type,
    required this.duration,
    required this.bottomOffset,
    required this.textDirection,
    required this.onDismiss,
    required this.onReady,
  });

  final String message;
  final EnsmenuNotificationType type;
  final Duration duration;
  final double bottomOffset;
  final TextDirection textDirection;
  final VoidCallback onDismiss;
  final void Function(_EnsmenuNotificationOverlayState state) onReady;

  @override
  State<_EnsmenuNotificationOverlay> createState() =>
      _EnsmenuNotificationOverlayState();
}

class _EnsmenuNotificationOverlayState
    extends State<_EnsmenuNotificationOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _fade;
  late final Animation<Offset> _slide;
  var _dismissed = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 320),
      reverseDuration: const Duration(milliseconds: 220),
    );
    _fade = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOutCubic,
      reverseCurve: Curves.easeInCubic,
    );
    _slide = Tween<Offset>(begin: const Offset(0, 0.18), end: Offset.zero)
        .animate(
          CurvedAnimation(
            parent: _controller,
            curve: Curves.easeOutCubic,
            reverseCurve: Curves.easeInCubic,
          ),
        );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      widget.onReady(this);
    });
  }

  void start(Duration duration) {
    _controller.forward();
    Future<void>.delayed(duration, () => dismiss());
  }

  Future<void> dismiss({bool immediately = false}) async {
    if (_dismissed) return;
    _dismissed = true;
    if (immediately) {
      widget.onDismiss();
      return;
    }
    await _controller.reverse();
    widget.onDismiss();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  _NotificationStyle _styleFor(EnsmenuNotificationType type) {
    return switch (type) {
      EnsmenuNotificationType.success => const _NotificationStyle(
        accent: AppColors.success,
        icon: Icons.check_circle_rounded,
        background: Color(0xFFF0FDF4),
      ),
      EnsmenuNotificationType.error => const _NotificationStyle(
        accent: AppColors.error,
        icon: Icons.error_outline_rounded,
        background: Color(0xFFFEF2F2),
      ),
      EnsmenuNotificationType.warning => const _NotificationStyle(
        accent: AppColors.warning,
        icon: Icons.warning_amber_rounded,
        background: Color(0xFFFFFBEB),
      ),
      EnsmenuNotificationType.info => const _NotificationStyle(
        accent: AppColors.accentPurple,
        icon: Icons.info_outline_rounded,
        background: AppColors.softPurple,
      ),
    };
  }

  @override
  Widget build(BuildContext context) {
    final style = _styleFor(widget.type);
    final horizontal = AppSpacing.md;

    return Positioned(
      left: horizontal,
      right: horizontal,
      bottom: widget.bottomOffset,
      child: SlideTransition(
        position: _slide,
        child: FadeTransition(
          opacity: _fade,
          child: Material(
            color: Colors.transparent,
            child: GestureDetector(
              onTap: dismiss,
              behavior: HitTestBehavior.opaque,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: style.background,
                  borderRadius: BorderRadius.circular(AppRadii.cardLg),
                  border: Border.all(
                    color: style.accent.withValues(alpha: 0.22),
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.textPrimary.withValues(alpha: 0.08),
                      blurRadius: 20,
                      offset: const Offset(0, 8),
                      spreadRadius: -6,
                    ),
                  ],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(AppRadii.cardLg),
                  child: IntrinsicHeight(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      textDirection: widget.textDirection,
                      children: [
                        Container(width: 4, color: style.accent),
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsetsDirectional.fromSTEB(
                              12,
                              12,
                              14,
                              12,
                            ),
                            child: Row(
                              textDirection: widget.textDirection,
                              children: [
                                Container(
                                  width: 32,
                                  height: 32,
                                  decoration: BoxDecoration(
                                    color: style.accent.withValues(alpha: 0.14),
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Icon(
                                    style.icon,
                                    size: 18,
                                    color: style.accent,
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    widget.message,
                                    textAlign:
                                        widget.textDirection ==
                                            TextDirection.rtl
                                        ? TextAlign.right
                                        : TextAlign.left,
                                    style: TextStyle(
                                      color: AppColors.textPrimary,
                                      fontSize: 13.5,
                                      height: 1.35,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _NotificationStyle {
  const _NotificationStyle({
    required this.accent,
    required this.icon,
    required this.background,
  });

  final Color accent;
  final IconData icon;
  final Color background;
}
