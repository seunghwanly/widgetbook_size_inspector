# Changelog

## 0.1.0

- Update package constraints for Widgetbook 3.25.0, Flutter 3.44+, and Dart 3.10+.
- Add Flutter lints 6.0.0 configuration.
- Replace root render view lookup with context-based hit testing for newer Flutter SDKs.
- Make intrinsic size measurement opt-in for better tap performance.
- Cancel stale overlay timers and repaint highlights only when bounds change.
- Add widget tests for hit testing, padding extraction, intrinsic measurement, and overlay auto-hide.

## 0.0.1

- Initial release of widgetbook_size_inspector
- SizeInspectorAddon for Widgetbook integration
- Accurate SVG widget sizing using RenderBox constraints
- Visual highlighting and information overlay
- Support for InteractiveViewer zoom and pan transformations
- Widget constraints, padding, and type information display
