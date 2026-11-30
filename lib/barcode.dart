import 'dart:convert';
import 'dart:io';
import 'model.dart';

class LookupException implements Exception {
  final String message;
  const LookupException(this.message);
}

class ProductLookup {
  DateTime? _last;
  Future<Food> find(String code) async {
    if (!validBarcode(code)) {
      throw const LookupException('Enter an 8, 12, 13 or 14 digit barcode.');
    }
    final now = DateTime.now();
    if (_last != null && now.difference(_last!) < const Duration(seconds: 5)) {
      throw const LookupException('Wait a few seconds before another lookup.');
    }
    _last = now;
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 6)
      ..userAgent = 'MacroTracker/1.0 (https://github.com/ash-heinz/macro-tracker)';
    try {
      return await _read(client, code).timeout(const Duration(seconds: 12));
    } finally {
      client.close(force: true);
    }
  }

  Future<Food> _read(HttpClient client, String code) async {
    final url = Uri.https('world.openfoodfacts.org', '/api/v2/product/$code.json', {'fields': 'product_name,brands,nutriments,nutrition_data_per,product_quantity_unit,serving_quantity_unit'});
    final request = await client.getUrl(url);
    request.followRedirects = false;
    final response = await request.close();
    if (response.statusCode == 429) throw const LookupException('Product lookup is busy. Try again later.');
    if (response.statusCode == 404) throw const LookupException('Barcode not found. You can add a custom food.');
    if (response.statusCode != 200) throw const LookupException('Product lookup is unavailable.');
    final bytes = <int>[];
    await for (final chunk in response) {
      if (bytes.length + chunk.length > 128 * 1024) throw const LookupException('Product response is too large.');
      bytes.addAll(chunk);
    }
    final data = jsonDecode(utf8.decode(bytes));
    if (data is! Map || data['status'] != 1 || data['product'] is! Map) {
      throw const LookupException('Barcode not found. You can add a custom food.');
    }
    return parseProduct(code, data['product'] as Map);
  }
}

Food parseProduct(String barcode, Map product) {
  final n = product['nutriments'];
  final name = product['product_name'];
  if (n is! Map || name is! String || name.trim().isEmpty) {
    throw const LookupException('This product has an incomplete label.');
  }
  final basis = '${product['nutrition_data_per'] ?? ''}'.trim().toLowerCase().replaceAll(' ', '');
  final unit = '${product['product_quantity_unit'] ?? ''}'.trim().toLowerCase();
  if (basis.contains('ml') || ['ml','l','cl','dl','fl oz','floz'].contains(unit)) {
    throw const LookupException('This label uses volume. Add a custom food with a known gram weight.');
  }
  const massUnits = ['g','kg','mg','oz','lb'];
  final servingUnit = '${product['serving_quantity_unit'] ?? ''}'.trim().toLowerCase();
  if (basis == 'serving' && !massUnits.contains(servingUnit)) {
    throw const LookupException('Serving weight is unconfirmed. Use gram values from the package for a custom food.');
  }
  if (!massUnits.contains(unit) || !['100g','serving'].contains(basis)) {
    throw const LookupException('Gram basis is unconfirmed. Use a custom food with the gram values from the package.');
  }
  final kj = number(n['energy-kj_100g']);
  final kcal = number(n['energy-kcal_100g']) ?? (kj == null ? null : kj / 4.184);
  final p = number(n['proteins_100g']), c = number(n['carbohydrates_100g']), f = number(n['fat_100g']);
  if (kcal == null || kcal > 1000 || [p,c,f].any((v) => v == null || v > 100)) {
    throw const LookupException('This product is missing usable calorie or macro values.');
  }
  final sodium = number(n['sodium_100g']);
  return Food('off:$barcode', name.trim(), 'Open Food Facts', Macros(kcal, p!, c!, f!),
      fiber: number(n['fiber_100g']), sodium: sodium == null ? null : sodium * 1000);
}
