import '../models/allergy_models.dart';
import 'ingredient_vocabulary.dart';

abstract final class EuAllergenCatalog {
  static final List<Restriction> all = IngredientVocabulary.all
      .where((term) => term.kind == RestrictionKind.euAllergen)
      .map((term) => term.restriction)
      .toList(growable: false);

  static Restriction? byId(String id) {
    for (final allergen in all) {
      if (allergen.id == id) return allergen;
    }
    return null;
  }
}
