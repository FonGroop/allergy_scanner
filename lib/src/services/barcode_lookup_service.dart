import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/scan_models.dart';

abstract class BarcodeLookupService {
  Future<BarcodeLookupResult> lookupByBarcode(String barcode);
}

class OpenFoodFactsBarcodeLookupService implements BarcodeLookupService {
  OpenFoodFactsBarcodeLookupService({
    this.endpoint = 'https://world.openfoodfacts.org/api/v2/product',
    http.Client? client,
  }) : _client = client ?? http.Client();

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

  final String endpoint;
  final http.Client _client;

  @override
  Future<BarcodeLookupResult> lookupByBarcode(String barcode) async {
    final normalized = barcode.trim();
    if (normalized.isEmpty) {
      return BarcodeLookupResult(
        barcode: normalized,
        status: BarcodeLookupStatus.failed,
        extraction: const IngredientExtraction(mainIngredients: [], traceIngredients: []),
        message: 'Scan or enter a barcode first.',
      );
    }

    try {
      final response = await _client.get(
        Uri.parse(
          '$endpoint/$normalized?fields=product_name,allergens_hierarchy,ingredients_hierarchy,traces_hierarchy,ingredients_analysis_tags',
        ),
      );

      if (response.statusCode >= 200 && response.statusCode < 300) {
        final dynamic jsonBody = jsonDecode(response.body);
        if (jsonBody is Map<String, dynamic>) {
          final status = jsonBody['status'];
          final product = jsonBody['product'];
          if (status == 1 && product is Map<String, dynamic>) {
            final extraction = IngredientExtraction(
              mainIngredients: _readTags(product['ingredients_hierarchy'])
                ..addAll(_readTags(product['allergens_hierarchy'])),
              traceIngredients: _readTags(product['traces_hierarchy']),
              rawText: jsonEncode(product),
            );

            return BarcodeLookupResult(
              barcode: normalized,
              status: BarcodeLookupStatus.found,
              productName: (product['product_name'] as String?)?.trim(),
              extraction: IngredientExtraction(
                mainIngredients: extraction.mainIngredients.toSet().toList(),
                traceIngredients: extraction.traceIngredients.toSet().toList(),
                rawText: extraction.rawText,
              ),
              message: 'Product found in Open Food Facts.',
            );
          }

          if (status == 0) {
            return _demoOrNotFound(
              normalized,
              'Product not found in Open Food Facts. Continue with ingredient scanning.',
            );
          }
        }
      }
    } catch (_) {
      final demoHit = _demoProducts[normalized];
      if (demoHit != null) {
        return BarcodeLookupResult(
          barcode: normalized,
          status: BarcodeLookupStatus.found,
          productName: demoHit.productName,
          extraction: demoHit.extraction,
          message: 'Loaded cached demo product while offline.',
        );
      }
    }

    return _demoOrNotFound(
      normalized,
      'Barcode lookup failed. Try ingredient scanning instead.',
    );
  }

  BarcodeLookupResult _demoOrNotFound(String barcode, String message) {
    final demoHit = _demoProducts[barcode];
    if (demoHit != null) {
      return BarcodeLookupResult(
        barcode: barcode,
        status: BarcodeLookupStatus.found,
        productName: demoHit.productName,
        extraction: demoHit.extraction,
        message: 'Loaded cached demo product.',
      );
    }

    return BarcodeLookupResult(
      barcode: barcode,
      status: BarcodeLookupStatus.notFound,
      extraction: const IngredientExtraction(mainIngredients: [], traceIngredients: []),
      message: message,
    );
  }

  List<String> _readTags(dynamic value) {
    final list = value as List<dynamic>? ?? const [];
    return list
        .map((item) => item.toString().trim())
        .where((item) => item.isNotEmpty)
        .map((item) => item.contains(':') ? item.split(':').last : item)
        .map((item) => item.replaceAll('-', ' ').replaceAll('_', ' ').trim())
        .where((item) => item.isNotEmpty)
        .toSet()
        .toList();
  }
}
