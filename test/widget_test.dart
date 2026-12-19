import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:inventaire_app/main.dart';
import 'package:inventaire_app/data/catalogue.dart';
import 'package:inventaire_app/data/inventory.dart';
import 'package:inventaire_app/widgets/menu_lateral.dart';
import 'package:sembast/sembast_memory.dart';

// Sembast cooperatively yields between writes. Advance both the test clock
// and the event loop used by the in-memory store created in setUp.
Future<void> settleWrite(WidgetTester tester, bool Function() done) async {
  for (int i = 0; i < 60 && !done(); i++) {
    await tester.runAsync(() => Future<void>.delayed(Duration.zero));
    await tester.pump(const Duration(milliseconds: 16));
  }
  await tester.pumpAndSettle();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    final font = FontLoader('Inter')
      ..addFont(rootBundle.load('assets/Inter.ttf'));
    await font.load();
    // Lecture réelle hors de l'horloge simulée des tests d'écran.
    await catalogue.index;
  });
  late Inventory data;
  setUp(() async {
    final db = await newDatabaseFactoryMemory().openDatabase('test');
    data = await Inventory.open(database: db, demo: true);
  });
  tearDown(() async => data.db.close());

  for (final size in [
    const Size(375, 780),
    const Size(600, 960),
    const Size(768, 1024),
    const Size(800, 1280),
    const Size(960, 600),
    const Size(1024, 680),
    const Size(1280, 800),
    const Size(1440, 900),
  ]) {
    testWidgets('Catalogue et fiche $size', (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = size;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(InventaireApp(data: data));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await tester.tap(find.text('Lessive liquide 2 L'));
      await tester.pumpAndSettle();
      expect(find.text('Modifier'), findsOneWidget);
      await tester.tap(find.text('Modifier'));
      await tester.pumpAndSettle();
      expect(find.text('Modifier le produit'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
  testWidgets('Recherche, grille et retour en liste', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(1280, 850);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(InventaireApp(data: data));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'eau de javel');
    await tester.pump(const Duration(milliseconds: 160));
    expect(find.text('Eau de Javel 2 L'), findsOneWidget);
    expect(find.text('Lessive liquide 2 L'), findsNothing);
    await tester.tap(find.byTooltip('Vue grille'));
    await tester.pumpAndSettle();
    expect(find.byType(GridView), findsOneWidget);
    await tester.tap(find.byTooltip('Vue liste'));
    await tester.pumpAndSettle();
    expect(find.text('Eau de Javel 2 L'), findsOneWidget);
  });

  testWidgets('Filtres tactiles et quantité sur téléphone', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(InventaireApp(data: data));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Filtres et tri'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ChoiceChip, 'Rupture'));
    await tester.tap(find.text('Appliquer'));
    await tester.pumpAndSettle();
    expect(find.text('Lessive liquide 2 L'), findsNothing);
    expect(find.text('Éponges grattantes lot de 3'), findsOneWidget);
    await tester.tap(
      find.byTooltip('Ajouter une unité · Éponges grattantes lot de 3'),
    );
    await settleWrite(tester, () => data.summary.empty == 1);
    expect(data.summary.empty, 1);
    expect(find.text('Éponges grattantes lot de 3'), findsNothing);
  });

  testWidgets('Ajout, validation et saisie française', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(1280, 800);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(InventaireApp(data: data));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ajouter un produit'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ajouter'));
    await tester.pumpAndSettle();
    expect(find.text('Nom obligatoire'), findsOneWidget);
    final input = find.byType(TextFormField);
    await tester.enterText(input.at(0), 'Test');
    await tester.enterText(input.at(3), '0000028');
    await tester.enterText(input.at(4), '35');
    await tester.enterText(input.at(5), '2,10');
    await tester.enterText(input.at(6), '2,95');
    await tester.tap(find.text('Ajouter'));
    await settleWrite(tester, () => data.byCode('0000028') != null);
    final p = data.byCode('0000028')!;
    expect(p.qty, 35);
    expect(p.margin, 85);
    expect(find.text('Produit ajouté'), findsOneWidget);
  });

  testWidgets('Toutes les sections en paysage et portrait 10 pouces', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    for (final size in [const Size(1280, 800), const Size(800, 1280)]) {
      tester.view.physicalSize = size;
      await tester.pumpWidget(InventaireApp(key: ValueKey(size), data: data));
      await tester.pumpAndSettle();
      for (final section in Section.values) {
        await tester.tap(find.byIcon(section.icon).first);
        await tester.pump(const Duration(milliseconds: 400));
        expect(tester.takeException(), isNull, reason: '$size $section');
      }
    }
  });

  testWidgets('Fiche préremplie depuis le catalogue, vente facultative', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(1280, 800);
    addTearDown(tester.view.reset);
    // Déjà en cache : la fiche n'attend plus que le décodage.
    await tester.runAsync(() => catalogue.find('3365000210703'));
    await tester.pumpWidget(InventaireApp(data: data));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ajouter un produit'));
    await tester.pumpAndSettle();
    final input = find.byType(TextFormField);
    await tester.enterText(input.at(3), '3365000210703');
    await settleWrite(
      tester,
      () => find.textContaining('Fiche préremplie').evaluate().isNotEmpty,
    );
    await tester.enterText(input.at(5), '1,40');
    await tester.tap(find.text('Ajouter'));
    await settleWrite(tester, () => data.byCode('3365000210703') != null);
    final p = data.byCode('3365000210703')!;
    expect(p.name, contains('Vinaigre'));
    expect(p.brand, 'Starwax');
    expect(p.category, 'Entretien');
    expect(p.margin, isNull);
  });

  testWidgets('Saisie du code au clavier en un seul appui', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(1280, 800);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(InventaireApp(data: data));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Scanner'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    final field = find.byType(TextField);
    await tester.tap(field);
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Réactiver la caméra'), findsOneWidget);
    expect(
      tester
          .state<EditableTextState>(find.byType(EditableText))
          .widget
          .focusNode
          .hasFocus,
      isTrue,
    );
    await tester.enterText(field, '200000000001');
    await tester.tap(find.text('Valider'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Modifier la quantité'), findsOneWidget);
  });
}
