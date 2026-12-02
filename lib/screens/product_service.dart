import 'dart:convert';
import 'dart:typed_data';
import 'package:http/http.dart' as http;
import '../supabase_options.dart';

/// Servicio encargado de toda la comunicación HTTP (CRUD) con Spring Boot.
class ProductService {
  // Parámetro clave: URLs candidatas de la API de Spring Boot (puerto 8090)
  // Se prueban automáticamente en orden: USB (adb reverse) -> Wi-Fi local -> Emulador Android
  static const List<String> _candidateBaseUrls = [
    'http://localhost:8090',
    'http://192.168.100.18:8090',
    'http://10.0.2.2:8090',
  ];

  static String baseUrl = _candidateBaseUrls.first;

  // Catálogo base de categorías en PostgreSQL (id_categoria -> nombre)
  static const Map<int, String> defaultCategories = {
    1: 'Frutas y verduras',
    2: 'Pastelería',
    3: 'Carnes y pescados',
    4: 'Lácteos y huevos',
    5: 'Bebidas',
    6: 'Licores',
    7: 'Cuidado personal',
    8: 'Despensa',
  };

  /// GET /products — Obtener todos los productos (con respaldo automático de URL)
  Future<List<dynamic>> fetchProducts() async {
    final urlsToTry = <String>[
      baseUrl,
      ..._candidateBaseUrls.where((u) => u != baseUrl),
    ];

    Object? lastError;
    for (final url in urlsToTry) {
      try {
        final response = await http
            .get(Uri.parse('$url/products'))
            .timeout(const Duration(seconds: 3));

        if (response.statusCode == 200) {
          baseUrl = url;
          return jsonDecode(response.body);
        }
        lastError = Exception('Código de estado: ${response.statusCode}');
      } catch (e) {
        lastError = e;
      }
    }

    throw Exception(lastError ?? 'No se pudo conectar con Spring Boot');
  }

  /// POST /products — Crear un nuevo producto
  Future<void> createProduct(Map<String, dynamic> payload) async {
    final response = await http.post(
      Uri.parse('$baseUrl/products'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode(payload),
    );

    if (response.statusCode != 200 && response.statusCode != 201) {
      throw Exception('Error al crear producto (${response.statusCode})');
    }
  }

  /// PUT /products/{id} — Actualizar un producto existente
  Future<void> updateProduct(
    int productId,
    Map<String, dynamic> payload,
  ) async {
    final bodyWithId = {...payload, 'productId': productId};
    final putResponse = await http.put(
      Uri.parse('$baseUrl/products/$productId'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode(bodyWithId),
    );

    if (putResponse.statusCode == 200 || putResponse.statusCode == 201) {
      return;
    }

    // Respaldo compatible si el servidor aún no se ha reiniciado con @PutMapping
    if (putResponse.statusCode == 405 || putResponse.statusCode == 404) {
      final postResponse = await http.post(
        Uri.parse('$baseUrl/products'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(bodyWithId),
      );
      if (postResponse.statusCode == 200 || postResponse.statusCode == 201) {
        return;
      }
    }

    throw Exception(
      'Error al actualizar producto (${putResponse.statusCode})',
    );
  }

  /// DELETE /products/{id} — Eliminar un producto por ID
  Future<void> deleteProduct(int productId) async {
    final response = await http.delete(
      Uri.parse('$baseUrl/products/$productId'),
    );

    if (response.statusCode != 200 && response.statusCode != 204) {
      throw Exception(
        'No se pudo eliminar (puede tener compras asociadas en la BD).',
      );
    }
  }

  /// Subir imagen seleccionada desde la galería al bucket público de Supabase Storage
  Future<String> uploadProductImage(
    Uint8List bytes,
    String originalFileName,
  ) async {
    if (supabaseUrl.contains('PEGAR_') || supabaseAnonKey.contains('PEGAR_')) {
      throw Exception(
        'Configura supabaseUrl y supabaseAnonKey en lib/supabase_options.dart',
      );
    }

    final cleanBaseUrl = supabaseUrl.endsWith('/')
        ? supabaseUrl.substring(0, supabaseUrl.length - 1)
        : supabaseUrl;

    final lowerName = originalFileName.toLowerCase();
    String ext = 'jpg';
    String contentType = 'image/jpeg';
    if (lowerName.endsWith('.png')) {
      ext = 'png';
      contentType = 'image/png';
    } else if (lowerName.endsWith('.webp')) {
      ext = 'webp';
      contentType = 'image/webp';
    }

    final fileName = 'prod_${DateTime.now().millisecondsSinceEpoch}.$ext';
    final uploadUri = Uri.parse(
      '$cleanBaseUrl/storage/v1/object/$supabaseBucket/$fileName',
    );

    final response = await http
        .post(
          uploadUri,
          headers: {
            'apikey': supabaseAnonKey,
            'Authorization': 'Bearer $supabaseAnonKey',
            'Content-Type': contentType,
            'x-upsert': 'true',
          },
          body: bytes,
        )
        .timeout(const Duration(seconds: 20));

    if (response.statusCode != 200 && response.statusCode != 201) {
      throw Exception(
        'Error Supabase (${response.statusCode}): ${response.body}',
      );
    }

    return '$cleanBaseUrl/storage/v1/object/public/$supabaseBucket/$fileName';
  }

  /// Helpers de formato para mostrar datos limpios en la UI
  static String getCategoryName(dynamic product) {
    if (product['category'] != null &&
        product['category']['category'] != null) {
      return product['category']['category'].toString();
    }
    final int? catId = int.tryParse(product['categoryId']?.toString() ?? '');
    if (catId != null && defaultCategories.containsKey(catId)) {
      return defaultCategories[catId]!;
    }
    return 'Sin categoría';
  }

  static String formatPrice(dynamic rawPrice) {
    final num? value = rawPrice is num
        ? rawPrice
        : num.tryParse(rawPrice?.toString() ?? '');
    if (value == null) return '\$0.00';
    return '\$${value.toStringAsFixed(2)}';
  }

  static int parseStock(dynamic rawStock) {
    if (rawStock is int) return rawStock;
    if (rawStock is num) return rawStock.toInt();
    return int.tryParse(rawStock?.toString() ?? '') ?? 0;
  }
}
