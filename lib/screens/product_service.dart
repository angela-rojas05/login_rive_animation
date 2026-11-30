import 'dart:convert';
import 'package:http/http.dart' as http;

/// Servicio encargado de toda la comunicación HTTP (CRUD) con Spring Boot.
class ProductService {
  // Parámetro clave: URL base de la API de Spring Boot (puerto 8090)
  // - Web / iOS Simulator / macOS / Celular USB (adb reverse): http://localhost:8090
  // - Emulador Android: http://10.0.2.2:8090
  static const String baseUrl = 'http://localhost:8090';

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

  /// GET /products — Obtener todos los productos
  Future<List<dynamic>> fetchProducts() async {
    final response = await http.get(Uri.parse('$baseUrl/products'));

    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    }
    throw Exception('Código de estado: ${response.statusCode}');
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
