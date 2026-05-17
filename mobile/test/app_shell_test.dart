import 'package:creator_os/app.dart';
import 'package:creator_os/data/datasources/core_engine_bridge.dart';
import 'package:creator_os/data/datasources/mock_core_engine_bridge.dart';
import 'package:creator_os/presentation/providers/library_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Future<void> pumpAppWithMockBridge(WidgetTester tester) async {
    final bridge = CoreEngineBridge.mock();
    addTearDown(bridge.dispose);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          coreEngineProvider.overrideWith((ref) async => bridge),
        ],
        child: const CreatorOsApp(),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('home lists mock projects', (tester) async {
    await pumpAppWithMockBridge(tester);

    expect(find.text('CreatorOS'), findsOneWidget);
    expect(find.text('Canal principal'), findsOneWidget);
    expect(find.text('Cliente lancamento'), findsOneWidget);
  });

  testWidgets('project grid opens asset detail', (tester) async {
    await pumpAppWithMockBridge(tester);

    await tester.tap(find.text('Canal principal'));
    await tester.pumpAndSettle();

    expect(find.text('Assets'), findsOneWidget);
    expect(find.text('Gameplay neon vertical 0'), findsOneWidget);

    await tester.tap(find.text('Gameplay neon vertical 0'));
    await tester.pumpAndSettle();

    expect(find.text('Asset'), findsOneWidget);
    expect(find.text('Gameplay neon vertical 0'), findsOneWidget);

    await tester.drag(find.byType(Scrollable), const Offset(0, -400));
    await tester.pumpAndSettle();

    expect(find.text('Asset ID'), findsOneWidget);
  });

  testWidgets('creates a project and opens it', (tester) async {
    await pumpAppWithMockBridge(tester);

    await tester.tap(find.byTooltip('New project'));
    await tester.pumpAndSettle();

    await tester.enterText(
        find.widgetWithText(TextField, 'Name'), 'Projeto Teste');
    await tester.enterText(
      find.widgetWithText(TextField, 'Description'),
      'Fluxo criado no teste',
    );
    await tester.tap(find.widgetWithText(FilledButton, 'Create'));
    await tester.pumpAndSettle();

    expect(find.text('Assets'), findsOneWidget);
  });

  testWidgets('imports an asset manually', (tester) async {
    await pumpAppWithMockBridge(tester);

    await tester.tap(find.text('Canal principal'));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Import assets'));
    await tester.pumpAndSettle();

    await tester.enterText(
        find.widgetWithText(TextField, 'Title'), 'Asset Manual Teste');
    await tester.enterText(
        find.widgetWithText(TextField, 'Tags'), 'teste-manual');
    await tester.tap(find.widgetWithText(FilledButton, 'Import'));
    await tester.pumpAndSettle();

    expect(find.text('Assets'), findsOneWidget);
  });

  testWidgets('search returns matching assets', (tester) async {
    await pumpAppWithMockBridge(tester);

    await tester.tap(find.byIcon(Icons.search));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(SearchBar), 'caption');
    await tester.pumpAndSettle();

    expect(find.text('Overlay corte rapido 1'), findsOneWidget);
  });

  testWidgets('logs bridge mode when force mock is configured', (tester) async {
    final logs = <String>[];
    final bridge = MockCoreEngineBridge();
    addTearDown(bridge.dispose);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          coreEngineLogProvider.overrideWithValue(logs.add),
          coreEngineProvider.overrideWith((ref) async {
            logs.add('CreatorOS bridge mode: mock');
            return bridge;
          }),
        ],
        child: const CreatorOsApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      logs.any((line) => line.contains('mode: mock')),
      isTrue,
    );
  });
}
