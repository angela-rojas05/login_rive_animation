import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;
import 'product_service.dart';
import 'product_card.dart';
import 'product_detail_screen.dart';
import 'product_form_dialog.dart';
import 'login_screen.dart';
import 'settings_screen.dart';

class ProductsScreen extends StatefulWidget {
  const ProductsScreen({super.key});

  @override
  State<ProductsScreen> createState() => _ProductsScreenState();
}

class _ProductsScreenState extends State<ProductsScreen> {
  final ProductService _productService = ProductService();
  final TextEditingController _searchCtrl = TextEditingController();
  final stt.SpeechToText _speech = stt.SpeechToText();

  late Future<List<dynamic>> _productsFuture;
  String _searchQuery = '';
  String _selectedCategory = 'Todas';
  bool _onlyLowStock = false;
  String _sortBy = 'stock'; // 'stock' | 'az' | 'price_asc' | 'price_desc'
  bool _isListening = false;

  @override
  void initState() {
    super.initState();
    _productsFuture = _productService.fetchProducts();
  }

  @override
  void dispose() {
    _speech.stop();
    _searchCtrl.dispose();
    super.dispose();
  }

  void _reloadProducts() {
    setState(() {
      _productsFuture = _productService.fetchProducts();
    });
  }

  // Hito 2 Extra (+3 pts): Búsqueda por voz con speech_to_text
  Future<void> _toggleVoiceSearch() async {
    if (_isListening) {
      await _speech.stop();
      if (!mounted) return;
      setState(() => _isListening = false);
      return;
    }

    try {
      final bool available = await _speech.initialize(
        onStatus: (status) {
          if ((status == 'done' || status == 'notListening') && mounted) {
            setState(() => _isListening = false);
          }
        },
        onError: (_) {
          if (mounted) {
            setState(() => _isListening = false);
          }
        },
      );

      if (!available) {
        if (!mounted) return;
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            const SnackBar(
              content: Text(
                'Micrófono o reconocimiento de voz no disponible en este dispositivo.',
              ),
              behavior: SnackBarBehavior.floating,
            ),
          );
        return;
      }

      if (!mounted) return;
      setState(() => _isListening = true);

      await _speech.listen(
        listenOptions: stt.SpeechListenOptions(localeId: 'es_MX'),
        onResult: (result) {
          if (!mounted) return;
          final spoken = result.recognizedWords.trim();
          setState(() {
            _searchCtrl.text = spoken;
            _searchQuery = spoken;
          });
        },
      );
    } catch (_) {
      if (!mounted) return;
      setState(() => _isListening = false);
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text('No se pudo activar la búsqueda por voz.'),
            behavior: SnackBarBehavior.floating,
          ),
        );
    }
  }

  Future<void> _openProductForm({Map<String, dynamic>? product}) async {
    final String? savedName = await showDialog<String>(
      context: context,
      builder: (_) => ProductFormDialog(
        productService: _productService,
        product: product,
      ),
    );

    if (savedName == null || !mounted) return;
    _reloadProducts();
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            product != null
                ? 'Producto "$savedName" actualizado correctamente.'
                : 'Producto "$savedName" creado correctamente.',
          ),
          backgroundColor: const Color(0xFF059669),
          behavior: SnackBarBehavior.floating,
        ),
      );
  }

  Future<void> _confirmDeleteProduct(Map<String, dynamic> product) async {
    final int? productId = int.tryParse(product['productId']?.toString() ?? '');
    if (productId == null) return;
    final String name = product['name']?.toString() ?? 'este producto';

    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Eliminar producto'),
        content: Text('¿Estás segura de que deseas eliminar "$name"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFDC2626),
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    try {
      await _productService.deleteProduct(productId);
      if (!mounted) return;
      _reloadProducts();
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text('Producto "$name" eliminado.'),
            backgroundColor: const Color(0xFF059669),
            behavior: SnackBarBehavior.floating,
          ),
        );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(e.toString().replaceAll('Exception: ', '')),
            backgroundColor: const Color(0xFFDC2626),
            behavior: SnackBarBehavior.floating,
          ),
        );
    }
  }

  String _formatCompactCurrency(double amount) {
    if (amount >= 1000000) {
      return '\$${(amount / 1000000).toStringAsFixed(1)}M';
    }
    if (amount >= 1000) {
      final int rounded = amount.round();
      final str = rounded.toString();
      final buffer = StringBuffer();
      for (int i = 0; i < str.length; i++) {
        final posFromRight = str.length - i;
        buffer.write(str[i]);
        if (posFromRight > 1 && posFromRight % 3 == 1) {
          buffer.write(',');
        }
      }
      return '\$$buffer';
    }
    return '\$${amount.toStringAsFixed(0)}';
  }

  Widget _buildHeaderIconButton({
    required IconData icon,
    required String tooltip,
    required VoidCallback onPressed,
    bool isDanger = false,
  }) {
    return Container(
      width: 36,
      height: 36,
      margin: const EdgeInsets.only(left: 6),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: IconButton(
        padding: EdgeInsets.zero,
        iconSize: 19,
        tooltip: tooltip,
        color: isDanger ? const Color(0xFFB91C1C) : const Color(0xFF64748B),
        icon: Icon(icon),
        onPressed: onPressed,
      ),
    );
  }

  Widget _buildOfflineErrorView() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 28.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: const Color(0xFFFEF2F2),
                shape: BoxShape.circle,
                border: Border.all(color: const Color(0xFFFECACA)),
              ),
              child: const Icon(
                Icons.cloud_off_rounded,
                size: 52,
                color: Color(0xFFDC2626),
              ),
            ),
            const SizedBox(height: 18),
            const Text(
              'Servidor no disponible',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.w700,
                color: Color(0xFF0F172A),
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'No fue posible conectar con la API de Spring Boot. Verifica que el servidor esté encendido y vuelve a intentarlo.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 14, color: Color(0xFF64748B)),
            ),
            const SizedBox(height: 22),
            ElevatedButton.icon(
              onPressed: _reloadProducts,
              icon: const Icon(Icons.refresh, size: 18),
              label: const Text('Reintentar'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildKpiDashboard(List<dynamic> allProducts) {
    final int totalCount = allProducts.length;
    int lowStockCount = 0;
    double totalValue = 0;

    for (final p in allProducts) {
      final int stock = ProductService.parseStock(p['stock']);
      final num price = p['price'] is num
          ? p['price'] as num
          : (num.tryParse(p['price']?.toString() ?? '') ?? 0);
      if (stock < 50) lowStockCount++;
      totalValue += price.toDouble() * stock;
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
      child: Row(
        children: [
          // KPI 1: Productos totales
          Expanded(
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFE2E8F0)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Productos',
                    style: TextStyle(fontSize: 12, color: Color(0xFF64748B)),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '$totalCount',
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF0F172A),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 8),
          // KPI 2: Poco stock (clickeable para filtrar alertas < 50)
          Expanded(
            child: InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: () => setState(() => _onlyLowStock = !_onlyLowStock),
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFFFEF3C7),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: const Color(0xFFD97706),
                    width: _onlyLowStock ? 2.0 : 1.0,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Poco stock',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFFB45309),
                          ),
                        ),
                        if (_onlyLowStock)
                          const Icon(
                            Icons.filter_alt,
                            size: 13,
                            color: Color(0xFFB45309),
                          ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '$lowStockCount',
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFFB45309),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          // KPI 3: Valor total del inventario
          Expanded(
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFE2E8F0)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Valor total',
                    style: TextStyle(fontSize: 12, color: Color(0xFF64748B)),
                  ),
                  const SizedBox(height: 4),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(
                      _formatCompactCurrency(totalValue),
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF0F172A),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchSortAndCategories(List<String> categories) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Barra de búsqueda con micrófono (voz) + selector de ordenamiento
          Row(
            children: [
              Expanded(
                child: SizedBox(
                  height: 42,
                  child: TextField(
                    controller: _searchCtrl,
                    onChanged: (value) =>
                        setState(() => _searchQuery = value.trim()),
                    decoration: InputDecoration(
                      hintText: _isListening
                          ? 'Escuchando producto...'
                          : 'Buscar producto...',
                      prefixIcon: const Icon(
                        Icons.search,
                        size: 20,
                        color: Color(0xFF64748B),
                      ),
                      suffixIcon: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (_searchQuery.isNotEmpty)
                            IconButton(
                              padding: EdgeInsets.zero,
                              constraints: const BoxConstraints(minWidth: 32),
                              icon: const Icon(
                                Icons.close,
                                size: 18,
                                color: Color(0xFF64748B),
                              ),
                              onPressed: () {
                                _searchCtrl.clear();
                                setState(() => _searchQuery = '');
                              },
                            ),
                          IconButton(
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints(minWidth: 36),
                            tooltip: 'Búsqueda por voz',
                            icon: Icon(
                              _isListening ? Icons.mic : Icons.mic_none,
                              size: 20,
                              color: _isListening
                                  ? const Color(0xFFDC2626)
                                  : const Color(0xFF0F766E),
                            ),
                            onPressed: _toggleVoiceSearch,
                          ),
                        ],
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                        vertical: 0,
                        horizontal: 12,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              // Selector de ordenamiento (Menor stock, A-Z, Precio)
              Container(
                height: 42,
                padding: const EdgeInsets.symmetric(horizontal: 8),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                ),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<String>(
                    value: _sortBy,
                    icon: const Icon(
                      Icons.keyboard_arrow_down,
                      size: 18,
                      color: Color(0xFF64748B),
                    ),
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF0F172A),
                    ),
                    items: const [
                      DropdownMenuItem(
                        value: 'stock',
                        child: Text('Menor stock'),
                      ),
                      DropdownMenuItem(value: 'az', child: Text('A–Z')),
                      DropdownMenuItem(
                        value: 'price_asc',
                        child: Text('Menor precio'),
                      ),
                      DropdownMenuItem(
                        value: 'price_desc',
                        child: Text('Mayor precio'),
                      ),
                    ],
                    onChanged: (val) {
                      if (val != null) {
                        setState(() => _sortBy = val);
                      }
                    },
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          // Chips horizontales sobrios de categorías
          SizedBox(
            height: 36,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: categories.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (context, index) {
                final cat = categories[index];
                final isSelected = cat == _selectedCategory;
                return ChoiceChip(
                  label: Text(cat),
                  selected: isSelected,
                  showCheckmark: false,
                  backgroundColor: Colors.white,
                  selectedColor: const Color(0xFF0F766E),
                  side: BorderSide(
                    color: isSelected
                        ? const Color(0xFF0F766E)
                        : const Color(0xFFE2E8F0),
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(999),
                  ),
                  labelStyle: TextStyle(
                    color: isSelected ? Colors.white : const Color(0xFF64748B),
                    fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                    fontSize: 12.5,
                  ),
                  onSelected: (_) => setState(() => _selectedCategory = cat),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        backgroundColor: Colors.white,
        foregroundColor: const Color(0xFF0F172A),
        elevation: 0,
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(1),
          child: Divider(height: 1, color: Color(0xFFE2E8F0)),
        ),
        title: Row(
          children: [
            Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                color: const Color(0xFF0F766E),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Icon(
                Icons.inventory_2_outlined,
                color: Colors.white,
                size: 18,
              ),
            ),
            const SizedBox(width: 10),
            const Text(
              'Inventario',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w600,
                color: Color(0xFF0F172A),
              ),
            ),
          ],
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: Row(
              children: [
                _buildHeaderIconButton(
                  icon: Icons.refresh,
                  tooltip: 'Actualizar inventario',
                  onPressed: _reloadProducts,
                ),
                _buildHeaderIconButton(
                  icon: Icons.settings_outlined,
                  tooltip: 'Configuración y perfil',
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const SettingsScreen()),
                    );
                  },
                ),
                _buildHeaderIconButton(
                  icon: Icons.logout,
                  tooltip: 'Cerrar sesión',
                  isDanger: true,
                  onPressed: () async {
                    await FirebaseAuth.instance.signOut();
                    if (!context.mounted) return;
                    Navigator.pushReplacement(
                      context,
                      MaterialPageRoute(builder: (_) => const LoginScreen()),
                    );
                  },
                ),
              ],
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: const Color(0xFF0F766E),
        foregroundColor: Colors.white,
        elevation: 2,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        onPressed: () => _openProductForm(),
        icon: const Icon(Icons.add),
        label: const Text(
          'Nuevo producto',
          style: TextStyle(fontWeight: FontWeight.w600),
        ),
      ),
      body: FutureBuilder<List<dynamic>>(
        future: _productsFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return _buildOfflineErrorView();
          }

          final allProducts = snapshot.data ?? [];
          final categories = <String>{
            'Todas',
            ...allProducts.map(ProductService.getCategoryName),
          }.toList();

          final filteredProducts = allProducts.where((product) {
            final name = (product['name'] ?? '').toString().toLowerCase();
            final category = ProductService.getCategoryName(product);
            final stock = ProductService.parseStock(product['stock']);

            final matchesSearch =
                _searchQuery.isEmpty ||
                name.contains(_searchQuery.toLowerCase());
            final matchesCategory =
                _selectedCategory == 'Todas' || category == _selectedCategory;
            final matchesLowStock = !_onlyLowStock || stock < 50;

            return matchesSearch && matchesCategory && matchesLowStock;
          }).toList();

          // Ordenamiento seleccionado
          filteredProducts.sort((a, b) {
            if (_sortBy == 'stock') {
              return ProductService.parseStock(
                a['stock'],
              ).compareTo(ProductService.parseStock(b['stock']));
            }
            if (_sortBy == 'az') {
              return (a['name'] ?? '').toString().toLowerCase().compareTo(
                (b['name'] ?? '').toString().toLowerCase(),
              );
            }
            final num priceA = a['price'] is num
                ? a['price'] as num
                : (num.tryParse(a['price']?.toString() ?? '') ?? 0);
            final num priceB = b['price'] is num
                ? b['price'] as num
                : (num.tryParse(b['price']?.toString() ?? '') ?? 0);
            return _sortBy == 'price_asc'
                ? priceA.compareTo(priceB)
                : priceB.compareTo(priceA);
          });

          return Column(
            children: [
              _buildKpiDashboard(allProducts),
              _buildSearchSortAndCategories(categories),
              const SizedBox(height: 8),
              Expanded(
                child: filteredProducts.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.search_off_rounded,
                              size: 48,
                              color: Color(0xFF94A3B8),
                            ),
                            const SizedBox(height: 8),
                            const Text(
                              'No se encontraron productos',
                              style: TextStyle(
                                fontSize: 15,
                                color: Color(0xFF64748B),
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            if (_onlyLowStock ||
                                _searchQuery.isNotEmpty ||
                                _selectedCategory != 'Todas') ...[
                              const SizedBox(height: 8),
                              TextButton(
                                onPressed: () {
                                  _searchCtrl.clear();
                                  setState(() {
                                    _searchQuery = '';
                                    _selectedCategory = 'Todas';
                                    _onlyLowStock = false;
                                  });
                                },
                                child: const Text('Limpiar filtros'),
                              ),
                            ],
                          ],
                        ),
                      )
                    : GridView.builder(
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 88),
                        gridDelegate:
                            const SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: 2,
                              crossAxisSpacing: 12,
                              mainAxisSpacing: 12,
                              childAspectRatio: 0.65,
                            ),
                        itemCount: filteredProducts.length,
                        itemBuilder: (context, index) {
                          final product = Map<String, dynamic>.from(
                            filteredProducts[index] as Map,
                          );
                          return ProductCard(
                            product: product,
                            onTap: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => ProductDetailScreen(
                                    product: product,
                                    onEdit: () =>
                                        _openProductForm(product: product),
                                    onDelete: () =>
                                        _confirmDeleteProduct(product),
                                  ),
                                ),
                              );
                            },
                            onEdit: () => _openProductForm(product: product),
                            onDelete: () => _confirmDeleteProduct(product),
                          );
                        },
                      ),
              ),
            ],
          );
        },
      ),
    );
  }
}
