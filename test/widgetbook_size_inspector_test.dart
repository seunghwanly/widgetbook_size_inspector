import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:widgetbook_size_inspector/src/widget_info_detector.dart';
import 'package:widgetbook_size_inspector/widgetbook_size_inspector.dart';

void main() {
  group('WidgetInfoDetector', () {
    testWidgets('detects rendered size and local bounds', (tester) async {
      final rootKey = GlobalKey();
      const targetKey = ValueKey('target');

      await tester.pumpWidget(
        Directionality(
          textDirection: TextDirection.ltr,
          child: Center(
            child: SizedBox(
              width: 200,
              height: 160,
              child: Stack(
                key: rootKey,
                children: const [
                  Positioned(
                    left: 30,
                    top: 40,
                    child: _HitTestProbe(key: targetKey, size: Size(48, 24)),
                  ),
                ],
              ),
            ),
          ),
        ),
      );

      final info = WidgetInfoDetector.detectWidgetAtPosition(
        rootKey.currentContext!,
        tester.getCenter(find.byKey(targetKey)),
      );

      expect(info, isNotNull);
      expect(info!.actualSize, const Size(48, 24));
      expect(info.position, tester.getTopLeft(find.byKey(targetKey)));
      expect(info.leftTopLocal, const Offset(30, 40));
      expect(info.rightBottomLocal, const Offset(78, 64));
      expect(info.key, targetKey);
      expect(info.parentType, isNotNull);
      expect(info.intrinsicSize, isNull);
    });

    testWidgets('reads padding from hit-test ancestors', (tester) async {
      final rootKey = GlobalKey();
      const targetKey = ValueKey('target');

      await tester.pumpWidget(
        Directionality(
          textDirection: TextDirection.ltr,
          child: Center(
            child: SizedBox(
              width: 200,
              height: 160,
              child: Stack(
                key: rootKey,
                children: const [
                  Positioned(
                    left: 20,
                    top: 24,
                    child: Padding(
                      padding: EdgeInsets.all(10),
                      child: _HitTestProbe(key: targetKey, size: Size(40, 20)),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );

      final info = WidgetInfoDetector.detectWidgetAtPosition(
        rootKey.currentContext!,
        tester.getCenter(find.byKey(targetKey)),
      );

      expect(info, isNotNull);
      expect(info!.padding, const EdgeInsets.all(10));
    });

    testWidgets('skips intrinsic dimensions until explicitly enabled', (
      tester,
    ) async {
      final rootKey = GlobalKey();
      const targetKey = ValueKey('target');
      var intrinsicCalls = 0;

      await tester.pumpWidget(
        Directionality(
          textDirection: TextDirection.ltr,
          child: SizedBox(
            width: 120,
            height: 120,
            child: Stack(
              key: rootKey,
              children: [
                Positioned(
                  left: 12,
                  top: 16,
                  child: _HitTestProbe(
                    key: targetKey,
                    size: const Size(36, 18),
                    onIntrinsic: () => intrinsicCalls += 1,
                  ),
                ),
              ],
            ),
          ),
        ),
      );

      final position = tester.getCenter(find.byKey(targetKey));

      final fastInfo = WidgetInfoDetector.detectWidgetAtPosition(
        rootKey.currentContext!,
        position,
      );

      expect(fastInfo, isNotNull);
      expect(fastInfo!.intrinsicSize, isNull);
      expect(intrinsicCalls, 0);

      final detailedInfo = WidgetInfoDetector.detectWidgetAtPosition(
        rootKey.currentContext!,
        position,
        includeIntrinsicSize: true,
      );

      expect(detailedInfo, isNotNull);
      expect(detailedInfo!.intrinsicSize, const Size(36, 18));
      expect(intrinsicCalls, 2);
    });
  });

  group('SizeInspectorAddon', () {
    testWidgets('shows overlay for selected widget then auto-hides', (
      tester,
    ) async {
      const targetKey = ValueKey('target');
      final addon = SizeInspectorAddon(
        overlayDuration: const Duration(milliseconds: 10),
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) {
              return addon.buildUseCase(
                context,
                const Center(
                  child: SizedBox(
                    width: 50,
                    height: 30,
                    child: ColoredBox(key: targetKey, color: Colors.blue),
                  ),
                ),
                true,
              );
            },
          ),
        ),
      );

      await tester.tap(find.byKey(targetKey));
      await tester.pump();

      expect(find.text('50.0 × 30.0'), findsOneWidget);

      await tester.pump(const Duration(milliseconds: 11));

      expect(find.text('50.0 × 30.0'), findsNothing);
    });
  });
}

class _HitTestProbe extends LeafRenderObjectWidget {
  const _HitTestProbe({required this.size, this.onIntrinsic, super.key});

  final Size size;
  final VoidCallback? onIntrinsic;

  @override
  RenderObject createRenderObject(BuildContext context) {
    return _RenderHitTestProbe(size, onIntrinsic);
  }

  @override
  void updateRenderObject(
    BuildContext context,
    covariant _RenderHitTestProbe renderObject,
  ) {
    renderObject
      ..preferredSize = size
      ..onIntrinsic = onIntrinsic;
  }
}

class _RenderHitTestProbe extends RenderBox {
  _RenderHitTestProbe(this.preferredSize, this.onIntrinsic);

  Size preferredSize;
  VoidCallback? onIntrinsic;

  @override
  bool hitTestSelf(Offset position) => true;

  @override
  void performLayout() {
    size = constraints.constrain(preferredSize);
  }

  @override
  double computeMinIntrinsicWidth(double height) {
    onIntrinsic?.call();
    return preferredSize.width;
  }

  @override
  double computeMinIntrinsicHeight(double width) {
    onIntrinsic?.call();
    return preferredSize.height;
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    context.canvas.drawRect(offset & size, Paint()..color = Colors.blue);
  }
}
