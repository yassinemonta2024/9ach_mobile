import 'package:nineach/models/models.dart';

/// Fake demo data, used ONLY when Firebase is not running (automated widget
/// tests and offline previews). The real app reads everything from Firestore
/// through the repositories in `lib/data/`.
class MockData {
  static const me = UserProfile(
    id: 'me',
    name: 'Yassine Saidi',
    initials: 'YS',
    school: 'Université de Tunis',
    field: 'Informatique',
    location: 'El Manar',
    rating: 4.8,
    reviewCount: 14,
  );
  static const hana = UserProfile(
    id: 'hana',
    name: 'Hana Ben Ali',
    initials: 'HB',
    school: 'Université de Tunis',
    field: 'Architecture',
    location: 'El Manar',
    rating: 4.9,
    reviewCount: 22,
  );
  static const adem = UserProfile(
    id: 'adem',
    name: 'Adem Trabelsi',
    initials: 'AT',
    school: 'INSAT',
    field: 'Génie logiciel',
    location: 'Charguia',
    rating: 4.7,
    reviewCount: 8,
  );
  static const categories = [
    'Livres',
    'Tech',
    'Logement',
    'Mode',
    'Fournitures',
  ];
  static const listings = [
    Listing(
      id: 'calc',
      title: 'Calculatrice scientifique',
      price: 38,
      category: 'Fournitures',
      condition: ListingCondition.veryGood,
      location: 'El Manar',
      image: 'assets/images/calculator_notebook.png',
      seller: hana,
      description: 'Très peu utilisée pour les modules d’analyse. Piles incluses, prête pour les examens.',
      isPopular: true,
      previousPrice: 45,
      brand: 'Casio',
      specifications: {'Modèle': 'fx-991EX', 'Alimentation': 'Piles incluses'},
    ),
    Listing(
      id: 'laptop',
      title: 'Laptop 14 pouces + sac',
      price: 780,
      category: 'Tech',
      condition: ListingCondition.good,
      location: 'Charguia',
      image: 'assets/images/laptop_bundle.png',
      seller: adem,
      description: 'Portable fiable pour les cours, chargeur et sac inclus. Remise en main propre sur campus.',
      isPopular: true,
      brand: 'Lenovo',
      specifications: {
        'Écran': '14 pouces',
        'RAM': '8 Go',
        'Stockage': '256 Go SSD',
      },
    ),
    Listing(
      id: 'lamp',
      title: 'Lampe de bureau ambrée',
      price: 45,
      category: 'Logement',
      condition: ListingCondition.veryGood,
      location: 'La Marsa',
      image: 'assets/images/desk_lamp.png',
      seller: hana,
      description: 'Lumière chaude, parfaite pour les révisions tardives. Ampoule LED incluse.',
      brand: 'IKEA',
      specifications: {'Ampoule': 'LED incluse', 'Lumière': 'Chaude'},
    ),
    Listing(
      id: 'notes',
      title: 'Notes d’algorithmique',
      price: 12,
      category: 'Livres',
      condition: ListingCondition.good,
      location: 'El Manar',
      image: 'assets/images/algorithmics_notes.png',
      seller: me,
      description:
          'Fiches structurées, exercices corrigés et résumés de cours.',
      status: ListingStatus.draft,
      specifications: {'Niveau': 'L1–L2', 'Format': 'Papier'},
    ),
  ];

  /// Conversation ids are the listing id: one thread per listing.
  static List<Conversation> conversations() => [
    Conversation(id: listings[0].id, person: hana, listing: listings[0]),
    Conversation(id: listings[1].id, person: adem, listing: listings[1]),
  ];

  static List<ChatMessage> messages(DateTime now) {
    final today = DateTime(now.year, now.month, now.day);
    ChatMessage msg(
      String id,
      String conversation,
      String sender,
      String text,
      DateTime at, {
      bool read = true,
    }) => ChatMessage(
      id: id,
      conversationId: conversation,
      senderId: sender,
      text: text,
      sentAt: at,
      read: read,
    );
    final calc = listings[0].id, laptop = listings[1].id;
    final yesterday = today.subtract(const Duration(days: 1));
    return [
      msg(
        'm1',
        calc,
        me.id,
        'Bonjour Hana ! La calculatrice est-elle toujours disponible ?',
        now.subtract(const Duration(minutes: 48)),
      ),
      msg(
        'm2',
        calc,
        hana.id,
        'Oui, je peux te la réserver jusqu’à demain.',
        now.subtract(const Duration(minutes: 9)),
        read: false,
      ),
      msg(
        'm3',
        calc,
        hana.id,
        'Les piles sont neuves 🙂',
        now.subtract(const Duration(minutes: 8)),
        read: false,
      ),
      msg(
        'm4',
        laptop,
        me.id,
        'Le chargeur est inclus ?',
        yesterday.add(const Duration(hours: 17, minutes: 5)),
      ),
      msg(
        'm5',
        laptop,
        adem.id,
        'Oui, avec le sac. On se retrouve devant la bibliothèque ?',
        yesterday.add(const Duration(hours: 17, minutes: 20)),
      ),
    ];
  }
}
