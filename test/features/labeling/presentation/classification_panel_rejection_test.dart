import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:monedasegura/core/catalogs/catalog_repository.dart';
import 'package:monedasegura/core/catalogs/fake_catalog_repository.dart';
import 'package:monedasegura/core/errors/failure.dart';
import 'package:monedasegura/core/local_writes/local_writes_store.dart';
import 'package:monedasegura/core/theme/app_theme.dart';
import 'package:monedasegura/features/auth/domain/analyst.dart';
import 'package:monedasegura/features/auth/presentation/controllers/session_controller.dart';
import 'package:monedasegura/features/labeling/data/fake_labeling_repository.dart';
import 'package:monedasegura/features/labeling/data/label_writer.dart';
import 'package:monedasegura/features/labeling/data/labeling_repository.dart';
import 'package:monedasegura/features/labeling/domain/classification_target.dart';
import 'package:monedasegura/features/labeling/domain/label_form.dart';
import 'package:monedasegura/features/labeling/presentation/classification_panel.dart';

class _SignedIn extends SessionController {
  @override
  Analyst? build() => const Analyst(
    id: 'a1',
    email: 'laura.gomez@monedasegura.test',
    fullName: 'Laura Gómez',
  );
}

/// Reads like the prototype but the database rejects every save with [key].
class _RejectingRepository extends FakeLabelingRepository {
  _RejectingRepository(this.key)
    : super(LocalLabelWriter(LocalWritesStore(delay: Duration.zero)));

  final String key;

  @override
  Future<SavedLabel> saveLabel({
    required int transactionId,
    required LabelForm form,
    required String analystId,
    required String analystName,
  }) async => throw Failure.validation(key: key);
}

/// N-02 when the database rejects the label (HU-04, F-02).
void main() {
  setUpAll(() async {
    await initializeDateFormatting('es');
    final font = FontLoader(AppText.fontFamily);
    for (final weight in ['Regular', 'Medium', 'SemiBold', 'Bold']) {
      font.addFont(rootBundle.load('assets/fonts/PlusJakartaSans-$weight.ttf'));
    }
    await font.load();
  });

  Future<void> pumpPanel(WidgetTester tester, {required String key}) async {
    tester.view
      ..physicalSize = const Size(1280, 1400)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          labelingRepositoryProvider.overrideWithValue(
            _RejectingRepository(key),
          ),
          catalogRepositoryProvider.overrideWithValue(FakeCatalogRepository()),
          sessionProvider.overrideWith(_SignedIn.new),
        ],
        child: MaterialApp(
          theme: AppTheme.light(),
          locale: const Locale('es'),
          supportedLocales: const [Locale('es')],
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          home: Scaffold(
            body: Align(
              alignment: Alignment.centerRight,
              child: SizedBox(
                width: AppLayout.sidePanelWidth,
                // Unlabeled, with an AI alert.
                child: ClassificationPanel(
                  transactionId: 48301,
                  onClose: () {},
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> tapText(WidgetTester tester, String text) async {
    await tester.ensureVisible(find.text(text).first);
    await tester.tap(find.text(text).first);
    await tester.pumpAndSettle();
  }

  Future<void> saveNotFraud(WidgetTester tester) async {
    await tapText(tester, 'No fraude');
    await tapText(tester, 'Alta');
    await tapText(tester, 'Guardar etiqueta');
  }

  testWidgets('the rejected rule shows under its field and in the banner', (
    tester,
  ) async {
    await pumpPanel(tester, key: 'justification_required');

    await saveNotFraud(tester);

    const message = 'Escribe una justificación: esta etiqueta la necesita.';
    expect(find.text('No se guardó la etiqueta'), findsOneWidget);
    expect(find.text('$message Tus datos siguen aquí.'), findsOneWidget);
    expect(find.text(message), findsOneWidget);
  });

  testWidgets('fixing the rejected field drops its message', (tester) async {
    await pumpPanel(tester, key: 'justification_required');
    await saveNotFraud(tester);

    await tester.enterText(find.byType(TextField), 'Pago habitual');
    await tester.pumpAndSettle();

    expect(
      find.text('Escribe una justificación: esta etiqueta la necesita.'),
      findsNothing,
    );
    expect(find.text('No se guardó la etiqueta'), findsNothing);
  });

  testWidgets('changing another field keeps the message', (tester) async {
    await pumpPanel(tester, key: 'justification_required');
    await saveNotFraud(tester);

    await tapText(tester, 'Muy alta');

    expect(
      find.text('Escribe una justificación: esta etiqueta la necesita.'),
      findsOneWidget,
    );
  });
}
