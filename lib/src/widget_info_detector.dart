import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

import 'models/widget_info.dart';

/// Detects widget information using RenderBox constraints.
class WidgetInfoDetector {
  WidgetInfoDetector._();

  /// Finds the widget at the given position and returns size information.
  static WidgetInfo? detectWidgetAtPosition(
    BuildContext context,
    Offset globalPosition, {
    bool includeIntrinsicSize = false,
    bool debugLogging = false,
  }) {
    final rootRenderObject = context.findRenderObject();
    if (rootRenderObject is! RenderBox ||
        !rootRenderObject.attached ||
        !rootRenderObject.hasSize) {
      _log(debugLogging, 'root render box unavailable');
      return null;
    }

    final result = BoxHitTestResult();
    final localPosition = rootRenderObject.globalToLocal(globalPosition);

    _log(debugLogging, 'detect at global=$globalPosition local=$localPosition');

    final hitSuccess = rootRenderObject.hitTest(
      result,
      position: localPosition,
    );

    if (!hitSuccess || result.path.isEmpty) {
      _log(debugLogging, 'no hit test result');
      return null;
    }

    final bestMatch = _smallestRenderBox(
      result.path,
      rootRenderObject,
      debugLogging: debugLogging,
    );

    if (bestMatch == null) {
      _log(debugLogging, 'no suitable render box');
      return null;
    }

    final leftTopGlobal = bestMatch.localToGlobal(Offset.zero);
    final rightBottomGlobal = bestMatch.localToGlobal(
      Offset(bestMatch.size.width, bestMatch.size.height),
    );
    final leftTopLocal = rootRenderObject.globalToLocal(leftTopGlobal);
    final rightBottomLocal = rootRenderObject.globalToLocal(rightBottomGlobal);

    _log(debugLogging, 'best=${bestMatch.runtimeType} size=${bestMatch.size}');

    final element = _extractDebugElement(bestMatch);

    return WidgetInfo(
      actualSize: bestMatch.size,
      constraints: bestMatch.constraints,
      position: leftTopGlobal,
      widgetType: bestMatch.runtimeType.toString(),
      intrinsicSize: includeIntrinsicSize ? _getIntrinsicSize(bestMatch) : null,
      padding:
          _extractPadding(bestMatch) ?? _extractPaddingFromPath(result.path),
      key: element?.widget.key,
      parentType: _extractParentType(element),
      leftTopLocal: leftTopLocal,
      rightBottomLocal: rightBottomLocal,
    );
  }

  static RenderBox? _smallestRenderBox(
    Iterable<HitTestEntry> path,
    RenderBox rootRenderBox, {
    required bool debugLogging,
  }) {
    RenderBox? bestMatch;
    var smallestArea = double.infinity;

    for (final entry in path) {
      final target = entry.target;
      if (target is! RenderBox || !target.attached || !target.hasSize) {
        continue;
      }

      if (target == rootRenderBox && bestMatch != null) {
        continue;
      }

      final size = target.size;
      final area = size.width * size.height;
      if (!area.isFinite || area <= 0) {
        continue;
      }

      _log(debugLogging, 'candidate=${target.runtimeType} size=$size');

      if (area < smallestArea) {
        bestMatch = target;
        smallestArea = area;
      }
    }

    return bestMatch;
  }

  static Size? _getIntrinsicSize(RenderBox renderBox) {
    try {
      final intrinsicWidth = renderBox.getMinIntrinsicWidth(double.infinity);
      final intrinsicHeight = renderBox.getMinIntrinsicHeight(double.infinity);

      if (intrinsicWidth.isFinite && intrinsicHeight.isFinite) {
        return Size(intrinsicWidth, intrinsicHeight);
      }
    } catch (e) {
      // Some render boxes do not support intrinsic dimensions.
    }
    return null;
  }

  static EdgeInsets? _extractPaddingFromPath(Iterable<HitTestEntry> path) {
    for (final entry in path) {
      final target = entry.target;
      if (target is RenderPadding) {
        return _extractPadding(target);
      }
    }

    return null;
  }

  static EdgeInsets? _extractPadding(RenderBox renderBox) {
    if (renderBox is RenderPadding) {
      final EdgeInsetsGeometry padding = renderBox.padding;
      return padding.resolve(TextDirection.ltr);
    }
    return null;
  }

  static Element? _extractDebugElement(RenderBox renderBox) {
    Element? element;

    assert(() {
      final debugCreator = renderBox.debugCreator;
      if (debugCreator is DebugCreator) {
        element = debugCreator.element;
      }
      return true;
    }());

    return element;
  }

  static String? _extractParentType(Element? element) {
    Element? parent;
    element?.visitAncestorElements((ancestor) {
      parent = ancestor;
      return false;
    });

    return parent?.widget.runtimeType.toString();
  }

  static void _log(bool enabled, String message) {
    if (enabled) {
      debugPrint('WidgetInfoDetector: $message');
    }
  }
}
