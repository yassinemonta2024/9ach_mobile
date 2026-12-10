import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:nineach/app.dart';
import 'package:nineach/core/auth/auth_repository.dart';
import 'package:nineach/core/theme/app_theme.dart';
import 'package:nineach/data/mock_marketplace_repository.dart';
import 'package:nineach/features/auth/login_screen.dart';
import 'package:nineach/features/auth/register_screen.dart';
import 'package:nineach/features/messages/chat_screen.dart';
import 'package:nineach/features/messages/messages_screen.dart';
import 'package:nineach/features/search/search_screen.dart';
import 'package:nineach/features/sell/create_listing_screen.dart';
import 'package:nineach/features/shell/marketplace_shell.dart';
import 'package:nineach/shared/widgets/listing_card.dart';
import 'package:nineach/state/app_controller.dart';

Widget _wrap(Widget home, {AppController? controller}) =>
    ChangeNotifierProvider(
      create: (_) => controller ?? AppController(),
      child: MaterialApp(theme: AppTheme.light(), home: home),
    );

void _phoneSize(WidgetTester tester) {
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

void main() {
  group('auth', () {
    testWidgets('onboarding leads to the login screen', (tester) async {
      _phoneSize(tester);
      await tester.pumpWidget(
        ChangeNotifierProvider(
          create: (_) => AppController(),
          child: const NineachApp(),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.text('TROUVE LES\nMEILLEURES\nAFFAIRES PRÈS\nDE TOI'),
        findsOneWidget,
      );
      await tester.tap(find.text('COMMENCER'));
      await tester.pumpAndSettle();

      expect(find.bySemanticsLabel('Bon retour 👋'), findsOneWidget);
    });

    testWidgets('login authenticates with the supplied Firebase credentials', (tester) async {
      _phoneSize(tester);
      final auth = _FakeAuthRepository();
      await tester.pumpWidget(_wrap(LoginScreen(authRepository: auth)));
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextFormField).at(0), 'demo@nineach.test');
      await tester.enterText(find.byType(TextFormField).at(1), 'mot-de-passe-test');
      await tester.tap(find.text('Se connecter'));
      await tester.pumpAndSettle();

      expect(auth.signedInWith, ('demo@nineach.test', 'mot-de-passe-test'));
      expect(find.text('Que cherches-tu ?'), findsOneWidget);
    });

    testWidgets('registration persists the entered Firebase profile', (tester) async {
      _phoneSize(tester);
      final auth = _FakeAuthRepository();
      await tester.pumpWidget(_wrap(RegisterScreen(authRepository: auth)));
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextFormField).at(0), 'Sana Trabelsi');
      await tester.enterText(find.byType(TextFormField).at(1), 'sana@univ.tn');
      await tester.enterText(find.byType(TextFormField).at(2), 'INSAT');
      await tester.enterText(find.byType(TextFormField).at(3), 'Informatique');
      await tester.enterText(find.byType(TextFormField).at(4), 'mot-de-passe-test');
      await tester.tap(find.textContaining('J’accepte'));
      final createButton = find.widgetWithText(FilledButton, 'Créer mon compte');
      await tester.drag(find.byType(ListView).first, const Offset(0, -500));
      await tester.pumpAndSettle();
      await tester.tap(createButton);
      await tester.pumpAndSettle();

      expect(auth.registeredEmail, 'sana@univ.tn');
      expect(auth.registeredProfile?.displayName, 'Sana Trabelsi');
      expect(find.text('Que cherches-tu ?'), findsOneWidget);
    });

    testWidgets('password visibility toggles', (tester) async {
      _phoneSize(tester);
      await tester.pumpWidget(_wrap(const LoginScreen()));
      await tester.pumpAndSettle();

      EditableText password() =>
          tester.widget<EditableText>(find.byType(EditableText).at(1));
      expect(password().obscureText, isTrue);
      await tester.tap(find.byTooltip('Afficher le mot de passe'));
      await tester.pumpAndSettle();
      expect(password().obscureText, isFalse);
    });

    testWidgets('reset password shows a confirmation and goes back', (
      tester,
    ) async {
      _phoneSize(tester);
      await tester.pumpWidget(_wrap(const LoginScreen()));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Mot de passe oublié ?'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextFormField), 'hana@univ.tn');
      await tester.tap(find.text('Envoyer le lien'));
      await tester.pumpAndSettle();

      expect(find.bySemanticsLabel('Vérifie ta boîte mail'), findsOneWidget);
      await tester.tap(find.text('Retour à la connexion'));
      await tester.pumpAndSettle();
      expect(find.bySemanticsLabel('Bon retour 👋'), findsOneWidget);
    });
  });

  testWidgets('search opened from home has a working back button', (
    tester,
  ) async {
    _phoneSize(tester);
    await tester.pumpWidget(_wrap(const MarketplaceShell()));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Que cherches-tu ?'));
    await tester.pumpAndSettle();
    expect(find.text('Recherche'), findsOneWidget);

    await tester.tap(find.byTooltip('Retour'));
    await tester.pumpAndSettle();
    expect(find.text('Recherche'), findsNothing);
    expect(find.text('Que cherches-tu ?'), findsOneWidget);
  });

  testWidgets('opens a listing card from the product shelf', (tester) async {
    await tester.pumpWidget(
      _wrap(
        Scaffold(
          body: SizedBox(
            width: 220,
            height: 360,
            child: ListingCard(item: MockMarketplaceRepository.listings.first),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Calculatrice scientifique'));
    await tester.pumpAndSettle();

    expect(find.text('Faire une offre'), findsOneWidget);
    expect(find.text('Hana Ben Ali'), findsOneWidget);
  });

  testWidgets('explore home renders and the seller card opens', (tester) async {
    _phoneSize(tester);
    await tester.pumpWidget(_wrap(const MarketplaceShell()));
    await tester.pumpAndSettle();

    expect(find.text('Que cherches-tu ?'), findsOneWidget);
    expect(find.text('Explorer'), findsOneWidget);

    await tester.tap(find.text('Calculatrice scientifique'));
    await tester.pumpAndSettle();
    await tester.dragFrom(const Offset(195, 600), const Offset(0, -500));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Hana Ben Ali'));
    await tester.pumpAndSettle();

    expect(find.text('À propos'), findsOneWidget);
    expect(find.text('Annonces'), findsOneWidget);
  });

  testWidgets('switching tabs animates and keeps the selected tab', (
    tester,
  ) async {
    _phoneSize(tester);
    await tester.pumpWidget(_wrap(const MarketplaceShell()));
    await tester.pumpAndSettle();

    await tester.tap(find.bySemanticsLabel('Messages'));
    await tester.pump(); // starts the ticker
    await tester.pump(const Duration(milliseconds: 100));
    // Mid-transition: the tab body is partially faded.
    final fade = tester.widget<FadeTransition>(
      find
          .ancestor(
            of: find.byType(IndexedStack),
            matching: find.byType(FadeTransition),
          )
          .first,
    );
    expect(fade.opacity.value, inExclusiveRange(0, 1));
    await tester.pumpAndSettle();

    expect(find.text('Hana Ben Ali'), findsOneWidget);
  });

  group('messaging', () {
    testWidgets('conversation list shows last message and unread count', (
      tester,
    ) async {
      await tester.pumpWidget(_wrap(const MessagesScreen()));
      await tester.pumpAndSettle();

      expect(find.text('Hana Ben Ali'), findsOneWidget);
      expect(find.text('Les piles sont neuves 🙂'), findsOneWidget);
      expect(find.text('2'), findsOneWidget);
      expect(
        find.text('Oui, avec le sac. On se retrouve devant la bibliothèque ?'),
        findsOneWidget,
      );
    });

    testWidgets('chat shows both sides and sends a message', (tester) async {
      _phoneSize(tester);
      final controller = AppController();
      await tester.pumpWidget(
        _wrap(
          ChatScreen(item: MockMarketplaceRepository.listings.first),
          controller: controller,
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.text(
          'Bonjour Hana ! La calculatrice est-elle toujours disponible ?',
        ),
        findsOneWidget,
      );
      expect(find.text('Les piles sont neuves 🙂'), findsOneWidget);
      expect(find.text('Aujourd’hui'), findsOneWidget);
      // Opening the chat marks the seller's messages as read.
      expect(controller.unreadIn('calc'), 0);
      // The laptop thread is not mixed into this one.
      expect(find.text('Le chargeur est inclus ?'), findsNothing);

      await tester.enterText(find.byType(TextField), 'Je passe à 14h');
      await tester.pump();
      await tester.tap(find.bySemanticsLabel('Envoyer'));
      await tester.pumpAndSettle();

      expect(find.text('Je passe à 14h'), findsOneWidget);
      expect(controller.lastMessageIn('calc')!.text, 'Je passe à 14h');
      expect(controller.lastMessageIn('laptop')!.text, isNot('Je passe à 14h'));
    });

    testWidgets('quick reply sends immediately', (tester) async {
      _phoneSize(tester);
      final controller = AppController();
      await tester.pumpWidget(
        _wrap(
          ChatScreen(item: MockMarketplaceRepository.listings[2]),
          controller: controller,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Écris à Hana'), findsOneWidget);
      await tester.tap(find.text('Toujours disponible ?'));
      await tester.pumpAndSettle();

      expect(controller.lastMessageIn('lamp')!.text, 'Toujours disponible ?');
      expect(find.text('Écris à Hana'), findsNothing);
    });
  });

  testWidgets('shows category-first search before displaying results', (
    tester,
  ) async {
    await tester.pumpWidget(_wrap(const SearchScreen()));

    expect(find.text('Parcourir par catégorie'), findsOneWidget);
    expect(find.text('Livres'), findsWidgets);
    expect(find.text('Tech'), findsWidgets);
    expect(find.text('Mobilité'), findsOneWidget);

    await tester.tap(find.text('Tech').first);
    await tester.pumpAndSettle();

    expect(find.text('Laptop 14 pouces + sac'), findsOneWidget);
  });

  testWidgets('keeps browse-category cards in two columns in a narrow pane', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(760, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      _wrap(
        const Center(child: SizedBox(width: 360, child: SearchScreen())),
      ),
    );
    await tester.pumpAndSettle();

    final card = find
        .ancestor(of: find.text('Livres').last, matching: find.byType(Ink))
        .first;
    expect(tester.getSize(card).width, lessThanOrEqualTo(160));
  });

  testWidgets('shows the one-page professional listing composer', (
    tester,
  ) async {
    await tester.pumpWidget(_wrap(const CreateListingScreen()));

    expect(find.text('NOUVELLE ANNONCE'), findsOneWidget);
    expect(find.text('PHOTOS'), findsOneWidget);
    expect(find.text('LES ESSENTIELS'), findsOneWidget);
    await tester.tap(find.text('Modifier'));
    await tester.pumpAndSettle();
    expect(find.text('Importer depuis l’appareil'), findsOneWidget);
  });
}

class _FakeAuthRepository implements AuthRepository {
  (String, String)? signedInWith;
  String? registeredEmail;
  dynamic registeredProfile;

  @override
  Future<void> signIn({required String email, required String password}) async {
    signedInWith = (email, password);
  }

  @override
  Future<void> register({
    required String email,
    required String password,
    required profile,
  }) async {
    registeredEmail = email;
    registeredProfile = profile;
  }

  @override
  Future<void> sendPasswordReset(String email) async {}

  @override
  Future<void> signOut() async {}

  @override
  Stream<bool> signedInChanges() => Stream.value(false);
}
