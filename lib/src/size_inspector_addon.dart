import 'dart:async';

import 'package:flutter/material.dart';
import 'package:widgetbook/widgetbook.dart';

import 'info_overlay.dart';
import 'models/widget_info.dart';
import 'widget_info_detector.dart';

/// A Widgetbook addon for accurate widget size inspection.
///
/// Uses RenderBox constraints instead of intrinsic dimensions to provide
/// accurate sizing information for SVG widgets and other constrained widgets.
class SizeInspectorAddon extends WidgetbookAddon<bool> {
  SizeInspectorAddon({
    this.includeIntrinsicSize = false,
    this.debugLogging = false,
    this.overlayDuration = const Duration(seconds: 5),
  }) : super(name: 'Size Inspector');

  final bool includeIntrinsicSize;
  final bool debugLogging;
  final Duration overlayDuration;

  @override
  List<Field> get fields => [
    BooleanField(name: 'enabled', initialValue: false),
  ];

  @override
  bool valueFromQueryGroup(Map<String, String> group) =>
      group['enabled']?.toLowerCase() == 'true';

  @override
  Widget buildUseCase(BuildContext context, Widget child, bool setting) {
    if (!setting) return child;

    return _SizeInspectorWrapper(
      includeIntrinsicSize: includeIntrinsicSize,
      debugLogging: debugLogging,
      overlayDuration: overlayDuration,
      child: child,
    );
  }
}

/// Internal wrapper that handles widget inspection.
class _SizeInspectorWrapper extends StatefulWidget {
  const _SizeInspectorWrapper({
    required this.child,
    required this.includeIntrinsicSize,
    required this.debugLogging,
    required this.overlayDuration,
  });

  final Widget child;
  final bool includeIntrinsicSize;
  final bool debugLogging;
  final Duration overlayDuration;

  @override
  State<_SizeInspectorWrapper> createState() => _SizeInspectorWrapperState();
}

class _SizeInspectorWrapperState extends State<_SizeInspectorWrapper> {
  WidgetInfo? _selectedWidgetInfo;
  Offset? _tapPosition;
  Timer? _hideTimer;

  @override
  void dispose() {
    _hideTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Listener(
      onPointerDown: _handlePointerDown,
      behavior: HitTestBehavior.translucent,
      child: Stack(
        children: [
          widget.child,

          // Visual highlight for selected widget.
          if (_selectedWidgetInfo != null) _buildHighlight(),

          // Overlay showing selected widget info.
          if (_selectedWidgetInfo != null && _tapPosition != null)
            InfoOverlay(
              widgetInfo: _selectedWidgetInfo!,
              position: _tapPosition!,
            ),
        ],
      ),
    );
  }

  void _handlePointerDown(PointerDownEvent event) {
    final widgetInfo = WidgetInfoDetector.detectWidgetAtPosition(
      context,
      event.position,
      includeIntrinsicSize: widget.includeIntrinsicSize,
      debugLogging: widget.debugLogging,
    );

    if (widgetInfo == null) {
      _clearSelection();
      return;
    }

    _log('selected ${widgetInfo.widgetType} at ${event.position}');
    _selectWidget(widgetInfo, event.localPosition);
  }

  void _selectWidget(WidgetInfo widgetInfo, Offset localPosition) {
    _hideTimer?.cancel();

    setState(() {
      _selectedWidgetInfo = widgetInfo;
      _tapPosition = localPosition;
    });

    if (widget.overlayDuration <= Duration.zero) {
      return;
    }

    _hideTimer = Timer(widget.overlayDuration, () {
      if (mounted) {
        setState(() {
          _selectedWidgetInfo = null;
          _tapPosition = null;
        });
      }
    });
  }

  void _clearSelection() {
    _hideTimer?.cancel();
    _hideTimer = null;

    if (_selectedWidgetInfo == null && _tapPosition == null) {
      return;
    }

    setState(() {
      _selectedWidgetInfo = null;
      _tapPosition = null;
    });
  }

  void _log(String message) {
    if (widget.debugLogging) {
      debugPrint('SizeInspector: $message');
    }
  }

  Widget _buildHighlight() {
    final info = _selectedWidgetInfo!;
    final leftTop = info.leftTopLocal;
    final rightBottom = info.rightBottomLocal;
    if (leftTop == null || rightBottom == null) {
      return const SizedBox.shrink();
    }

    return Positioned.fill(
      child: IgnorePointer(
        child: RepaintBoundary(
          child: CustomPaint(
            painter: _WidgetRectanglePainter(
              leftTop: leftTop,
              rightBottom: rightBottom,
            ),
          ),
        ),
      ),
    );
  }
}

/// Custom painter for widget rectangle overlay.
class _WidgetRectanglePainter extends CustomPainter {
  const _WidgetRectanglePainter({
    required this.leftTop,
    required this.rightBottom,
  });

  final Offset leftTop;
  final Offset rightBottom;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xFF1976D2)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0;

    final fillPaint = Paint()
      ..color = const Color(0xFF1976D2).withAlpha(40)
      ..style = PaintingStyle.fill;

    final rect = Rect.fromLTRB(
      leftTop.dx,
      leftTop.dy,
      rightBottom.dx,
      rightBottom.dy,
    );

    canvas.drawRect(rect, fillPaint);
    canvas.drawRect(rect, paint);
  }

  @override
  bool shouldRepaint(covariant _WidgetRectanglePainter oldDelegate) {
    return oldDelegate.leftTop != leftTop ||
        oldDelegate.rightBottom != rightBottom;
  }
}
