import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:nagaw_business_ai/features/auth/data/auth_repository.dart';
import 'package:nagaw_business_ai/features/auth/presentation/providers/auth_provider.dart';
import 'package:nagaw_business_ai/features/auth/presentation/screens/phone_screen.dart';
import 'package:nagaw_business_ai/l10n/generated/app_localizations.dart';

class MockAuthRepository extends Mock implements AuthRepository {}

Widget _wrap(Widget child, {List<Override> overrides = const []}) {
  return ProviderScope(
    overrides: overrides,
    child: MaterialApp(
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: const [Locale('fr')],
      home: child,
    ),
  );
}

void main() {
  late MockAuthRepository mockRepo;

  setUp(() {
    mockRepo = MockAuthRepository();
    // getMe() est appelé au démarrage du AuthNotifier
    when(() => mockRepo.getMe()).thenAnswer((_) async => null);
  });

  List<Override> overrides() => [
        authRepositoryProvider.overrideWithValue(mockRepo),
      ];

  testWidgets('affiche le champ téléphone et le bouton envoyer', (tester) async {
    await tester.pumpWidget(_wrap(const PhoneScreen(), overrides: overrides()));
    await tester.pumpAndSettle();

    expect(find.byType(TextFormField), findsOneWidget);
    expect(find.byType(ElevatedButton), findsOneWidget);
  });

  testWidgets('le bouton est actif par défaut', (tester) async {
    await tester.pumpWidget(_wrap(const PhoneScreen(), overrides: overrides()));
    await tester.pumpAndSettle();

    final button = tester.widget<ElevatedButton>(find.byType(ElevatedButton));
    expect(button.onPressed, isNotNull);
  });

  testWidgets('affiche erreur de validation si numéro trop court', (tester) async {
    await tester.pumpWidget(_wrap(const PhoneScreen(), overrides: overrides()));
    await tester.pumpAndSettle();

    // Effacer le texte pré-rempli (+221) et mettre un numéro invalide
    await tester.enterText(find.byType(TextFormField), '+221');
    await tester.tap(find.byType(ElevatedButton));
    await tester.pumpAndSettle();

    expect(find.textContaining('invalide'), findsOneWidget);
    verifyNever(() => mockRepo.sendOtp(any()));
  });

  testWidgets('appelle sendOtp avec un numéro valide', (tester) async {
    when(() => mockRepo.sendOtp(any())).thenAnswer((_) async {});

    await tester.pumpWidget(_wrap(const PhoneScreen(), overrides: overrides()));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextFormField), '+221770000000');
    await tester.tap(find.byType(ElevatedButton));
    await tester.pump();

    verify(() => mockRepo.sendOtp('+221770000000')).called(1);
  });

  testWidgets('ne pas appeler sendOtp si le formulaire est invalide', (tester) async {
    await tester.pumpWidget(_wrap(const PhoneScreen(), overrides: overrides()));
    await tester.pumpAndSettle();

    // Laisser la valeur initiale "+221" (trop courte)
    await tester.tap(find.byType(ElevatedButton));
    await tester.pumpAndSettle();

    verifyNever(() => mockRepo.sendOtp(any()));
  });

  testWidgets('pré-remplit le champ avec +221', (tester) async {
    await tester.pumpWidget(_wrap(const PhoneScreen(), overrides: overrides()));
    await tester.pumpAndSettle();

    final field = tester.widget<EditableText>(find.byType(EditableText));
    expect(field.controller.text, '+221');
  });
}
