import 'package:get/get.dart';
import 'package:flutter/material.dart';
import 'package:pull_down_button/pull_down_button.dart';

import 'package:xlist/common/index.dart';

class PullDownMenuAction<T> {
  final String title;
  final T value;
  final IconData? icon;
  final Widget? iconWidget;
  final bool isDestructive;
  final bool selected;
  final bool enabled;

  const PullDownMenuAction({
    required this.title,
    required this.value,
    this.icon,
    this.iconWidget,
    this.isDestructive = false,
    this.selected = false,
    this.enabled = true,
  });
}

class PullDownMenuHelper {
  static const double _minAnchorHeight = 44;

  static Rect rectFromKey(GlobalKey key) {
    final context = key.currentContext;
    if (context == null) return Rect.zero;

    final renderObject = context.findRenderObject();
    if (renderObject is! RenderBox) return Rect.zero;

    final offset = renderObject.localToGlobal(Offset.zero);
    return offset & renderObject.size;
  }

  static Rect rectFromKeyLeft(
    GlobalKey key, {
    double width = 1,
    double height = 1,
    double inset = 12,
    double dy = 0,
  }) {
    final context = key.currentContext;
    if (context == null) return Rect.zero;

    final renderObject = context.findRenderObject();
    if (renderObject is! RenderBox) return Rect.zero;

    final offset = renderObject.localToGlobal(Offset.zero);
    final dx = offset.dx + inset;
    final resolvedDy = offset.dy + (renderObject.size.height - height) / 2 + dy;
    return Offset(dx, resolvedDy) & Size(width, height);
  }

  static Rect rectFromKeyBottomLeft(
    GlobalKey key, {
    double width = 1,
    double height = 1,
    double inset = 12,
    double dy = 0,
  }) {
    final context = key.currentContext;
    if (context == null) return Rect.zero;

    final renderObject = context.findRenderObject();
    if (renderObject is! RenderBox) return Rect.zero;

    final offset = renderObject.localToGlobal(Offset.zero);
    final resolvedHeight =
        height < _minAnchorHeight ? _minAnchorHeight : height;
    final dx = offset.dx + inset;
    final resolvedDy =
        offset.dy + renderObject.size.height - resolvedHeight + dy;
    return Offset(dx, resolvedDy) & Size(width, resolvedHeight);
  }

  static Rect rectFromKeyRight(
    GlobalKey key, {
    double width = 1,
    double height = 1,
    double inset = 20,
  }) {
    final context = key.currentContext;
    if (context == null) return Rect.zero;

    final renderObject = context.findRenderObject();
    if (renderObject is! RenderBox) return Rect.zero;

    final offset = renderObject.localToGlobal(Offset.zero);
    final dx = offset.dx + renderObject.size.width - inset - width;
    final dy = offset.dy + (renderObject.size.height - height) / 2;
    return Offset(dx, dy) & Size(width, height);
  }

  static Rect rectFromKeyBottomRight(
    GlobalKey key, {
    double width = 1,
    double height = 1,
    double inset = 20,
    double dy = 0,
  }) {
    final context = key.currentContext;
    if (context == null) return Rect.zero;

    final renderObject = context.findRenderObject();
    if (renderObject is! RenderBox) return Rect.zero;

    final offset = renderObject.localToGlobal(Offset.zero);
    final resolvedHeight =
        height < _minAnchorHeight ? _minAnchorHeight : height;
    final dx = offset.dx + renderObject.size.width - inset - width;
    final resolvedDy =
        offset.dy + renderObject.size.height - resolvedHeight + dy;
    return Offset(dx, resolvedDy) & Size(width, resolvedHeight);
  }

  static Rect rectFromPosition(
    Offset position, {
    Size size = const Size(1, 1),
  }) {
    return position & size;
  }

  static Future<T?> show<T>({
    required Rect position,
    required List<PullDownMenuAction<T>> actions,
    String? title,
    BuildContext? context,
    double menuOffset = 16,
    double? width,
    double? accessibilityWidth,
  }) async {
    if (actions.isEmpty) return null;

    T? result;
    final resolvedContext = context ?? Get.overlayContext ?? Get.context!;
    final resolvedPosition = position == Rect.zero
        ? Offset(
              MediaQuery.of(resolvedContext).size.width / 2,
              MediaQuery.of(resolvedContext).size.height / 2,
            ) &
            const Size(1, 1)
        : position;
    final menuEntries = <PullDownMenuEntry>[
      if (title != null && title.isNotEmpty)
        PullDownMenuTitle(title: Text(title)),
      ...actions.map(
        (action) => PullDownMenuItem.selectable(
          title: action.title,
          icon: action.icon,
          iconWidget: action.iconWidget,
          enabled: action.enabled,
          isDestructive: action.isDestructive,
          selected: action.selected,
          onTap: () => result = action.value,
        ),
      ),
    ];

    await showPullDownMenu(
      context: resolvedContext,
      items: menuEntries,
      position: resolvedPosition,
      menuOffset: menuOffset,
      routeTheme: PullDownMenuRouteTheme(
        width: width ?? CommonUtils.pullDownMenuWidth(resolvedContext),
        accessibilityWidth: accessibilityWidth ??
            CommonUtils.pullDownMenuAccessibilityWidth(resolvedContext),
      ),
    );

    return result;
  }
}
