import '../models/scan_models.dart';

abstract class BarcodeLookupService {
  Future<({String? productName, IngredientExtraction extraction})> lookupByBarcode(
    String barcode,
  );
}

class DemoBarcodeLookupService implements BarcodeLookupService {
  static const Map<String, ({String productName, IngredientExtraction extraction})>
      _demoProducts = {
    '5900820000011': (
      productName: 'Łaciate Milk 3.2%',
      extraction: IngredientExtraction(
        mainIngredients: ['milk'],
        traceIngredients: [],
      ),
    ),
    '7622210449283': (
      productName: 'Chocolate Cookies',
      extraction: IngredientExtraction(
        mainIngredients: ['wheat flour', 'sugar', 'cocoa butter'],
        traceIngredients: ['nuts'],
      ),
    ),
    '3017620422003': (
      productName: 'Hazelnut Spread',
      extraction: IngredientExtraction(
        mainIngredients: ['sugar', 'hazelnuts', 'skimmed milk powder'],
        traceIngredients: [],
      ),
    ),
  };

  @override
  Future<({String? productName, IngredientExtraction extraction})> lookupByBarcode(
    String barcode,
  ) async {
    await Future<void>.delayed(const Duration(milliseconds: 700));

    final normalized = barcode.trim();
    final hit = _demoProducts[normalized];

    if (hit != null) {
      return (
        productName: hit.productName,
        extraction: hit.extraction,
      );
    }

    return (
      productName: 'Unknown product',
      extraction: const IngredientExtraction(
        mainIngredients: ['unknown ingredients'],
        traceIngredients: ['information unavailable'],
      ),
    );
  }
}
