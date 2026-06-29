import 'package:flutter/material.dart';
import 'package:widgetbook/widgetbook.dart';
import 'package:widgetbook_size_inspector/widgetbook_size_inspector.dart';

void main() {
  runApp(const SizeInspectorExample());
}

class SizeInspectorExample extends StatelessWidget {
  const SizeInspectorExample({super.key});

  @override
  Widget build(BuildContext context) {
    return Widgetbook.material(
      directories: [
        WidgetbookComponent(
          name: 'Sample',
          useCases: [
            WidgetbookUseCase(
              name: 'Constrained icon',
              builder: (context) {
                return const Center(
                  child: SizedBox.square(
                    dimension: 16,
                    child: Icon(Icons.favorite, size: 24),
                  ),
                );
              },
            ),
          ],
        ),
      ],
      addons: [SizeInspectorAddon()],
    );
  }
}
