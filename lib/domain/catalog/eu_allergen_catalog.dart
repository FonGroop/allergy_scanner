import '../models/allergy_models.dart';

abstract final class EuAllergenCatalog {
  static const List<Restriction> all = [
    Restriction(
      id: 'en:gluten',
      displayName: 'Gluten',
      kind: RestrictionKind.euAllergen,
      aliases: [
        'wheat',
        'pszenica',
        'rye',
        'żyto',
        'barley',
        'jęczmień',
        'oats',
        'owies',
        'spelt',
        'orkisz',
      ],
    ),
    Restriction(
      id: 'en:crustaceans',
      displayName: 'Crustaceans',
      kind: RestrictionKind.euAllergen,
      aliases: ['crustacean', 'shellfish', 'skorupiaki', 'shrimp', 'krewetki'],
    ),
    Restriction(
      id: 'en:eggs',
      displayName: 'Eggs',
      kind: RestrictionKind.euAllergen,
      aliases: ['egg', 'jajko', 'jaja', 'albumin', 'albumina'],
    ),
    Restriction(
      id: 'en:fish',
      displayName: 'Fish',
      kind: RestrictionKind.euAllergen,
      aliases: ['fish', 'ryba', 'ryby'],
    ),
    Restriction(
      id: 'en:peanuts',
      displayName: 'Peanuts',
      kind: RestrictionKind.euAllergen,
      aliases: ['peanut', 'arachid', 'orzeszki ziemne', 'orzechy arachidowe'],
    ),
    Restriction(
      id: 'en:soybeans',
      displayName: 'Soy',
      kind: RestrictionKind.euAllergen,
      aliases: [
        'soy',
        'soya',
        'soja',
        'soybean',
        'lecithin soy',
        'lecytyna sojowa',
      ],
    ),
    Restriction(
      id: 'en:milk',
      displayName: 'Milk',
      kind: RestrictionKind.euAllergen,
      aliases: [
        'milk',
        'mleko',
        'casein',
        'kazeina',
        'whey',
        'serwatka',
        'lactoglobulin',
        'laktoalbumina',
      ],
    ),
    Restriction(
      id: 'en:nuts',
      displayName: 'Tree nuts',
      kind: RestrictionKind.euAllergen,
      aliases: [
        'nuts',
        'orzechy',
        'almond',
        'migdały',
        'hazelnut',
        'orzech laskowy',
        'walnut',
        'orzech włoski',
        'cashew',
        'nerkowce',
        'pistachio',
        'pistacje',
        'pecan',
        'macadamia',
      ],
    ),
    Restriction(
      id: 'en:celery',
      displayName: 'Celery',
      kind: RestrictionKind.euAllergen,
      aliases: ['celery', 'seler'],
    ),
    Restriction(
      id: 'en:mustard',
      displayName: 'Mustard',
      kind: RestrictionKind.euAllergen,
      aliases: ['mustard', 'gorczyca', 'musztarda'],
    ),
    Restriction(
      id: 'en:sesame-seeds',
      displayName: 'Sesame',
      kind: RestrictionKind.euAllergen,
      aliases: ['sesame', 'sezam', 'tahini'],
    ),
    Restriction(
      id: 'en:sulphur-dioxide-and-sulphites',
      displayName: 'Sulphites',
      kind: RestrictionKind.euAllergen,
      aliases: [
        'sulphite',
        'sulfite',
        'siarczyny',
        'dwutlenek siarki',
        'e220',
        'e221',
        'e222',
        'e223',
        'e224',
        'e225',
        'e226',
        'e227',
        'e228',
      ],
    ),
    Restriction(
      id: 'en:lupin',
      displayName: 'Lupin',
      kind: RestrictionKind.euAllergen,
      aliases: ['lupin', 'łubin'],
    ),
    Restriction(
      id: 'en:molluscs',
      displayName: 'Molluscs',
      kind: RestrictionKind.euAllergen,
      aliases: [
        'mollusc',
        'mollusk',
        'mięczaki',
        'squid',
        'kałamarnica',
        'mussel',
        'małże',
      ],
    ),
  ];

  static Restriction? byId(String id) {
    for (final allergen in all) {
      if (allergen.id == id) return allergen;
    }
    return null;
  }
}
