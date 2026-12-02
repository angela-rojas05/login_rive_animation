import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'product_service.dart';

/// Diálogo reutilizable para Crear (POST) o Editar (PUT) un producto.
class ProductFormDialog extends StatefulWidget {
  final ProductService productService;
  final Map<String, dynamic>? product;

  const ProductFormDialog({
    super.key,
    required this.productService,
    this.product,
  });

  @override
  State<ProductFormDialog> createState() => _ProductFormDialogState();
}

class _ProductFormDialogState extends State<ProductFormDialog> {
  late final TextEditingController _nameCtrl;
  late final TextEditingController _priceCtrl;
  late final TextEditingController _stockCtrl;
  late final TextEditingController _imageUrlCtrl;
  late int _selectedCategoryId;

  String? _formError;
  bool _isSaving = false;
  bool _isUploadingImage = false;
  final ImagePicker _picker = ImagePicker();

  bool get _isEditing => widget.product != null;

  @override
  void initState() {
    super.initState();
    final p = widget.product;
    _nameCtrl = TextEditingController(text: p?['name']?.toString() ?? '');
    _priceCtrl = TextEditingController(text: p?['price']?.toString() ?? '');
    _stockCtrl = TextEditingController(text: p?['stock']?.toString() ?? '');
    _imageUrlCtrl = TextEditingController(
      text: p?['imageUrl']?.toString() ?? '',
    );

    final parsedCat = int.tryParse(p?['categoryId']?.toString() ?? '') ?? 1;
    _selectedCategoryId = ProductService.defaultCategories.containsKey(parsedCat)
        ? parsedCat
        : 1;
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _priceCtrl.dispose();
    _stockCtrl.dispose();
    _imageUrlCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickAndUploadImage() async {
    try {
      final XFile? picked = await _picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1024,
        maxHeight: 1024,
        imageQuality: 75,
      );
      if (picked == null) return;

      if (!mounted) return;
      setState(() {
        _formError = null;
        _isUploadingImage = true;
      });

      final bytes = await picked.readAsBytes();
      final publicUrl = await widget.productService.uploadProductImage(
        bytes,
        picked.name,
      );

      if (!mounted) return;
      setState(() {
        _imageUrlCtrl.text = publicUrl;
        _isUploadingImage = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isUploadingImage = false;
        _formError = e.toString().replaceAll('Exception: ', '');
      });
    }
  }

  Future<void> _onSubmit() async {
    final name = _nameCtrl.text.trim();
    final price = double.tryParse(_priceCtrl.text.trim());
    final stock = int.tryParse(_stockCtrl.text.trim());
    final imageUrl = _imageUrlCtrl.text.trim();

    if (name.isEmpty || price == null || stock == null) {
      setState(() {
        _formError = 'Completa nombre, precio válido y stock entero.';
      });
      return;
    }

    setState(() {
      _formError = null;
      _isSaving = true;
    });

    final payload = <String, dynamic>{
      'name': name,
      'categoryId': _selectedCategoryId,
      'price': price,
      'stock': stock,
      'active': true,
      'imageUrl': imageUrl.isEmpty ? null : imageUrl,
    };

    try {
      if (_isEditing) {
        final int id = int.parse(widget.product!['productId'].toString());
        await widget.productService.updateProduct(id, payload);
      } else {
        await widget.productService.createProduct(payload);
      }

      if (!mounted) return;
      FocusScope.of(context).unfocus();
      Navigator.pop(context, name);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isSaving = false;
        _formError = e.toString().replaceAll('Exception: ', '');
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final double dialogWidth = MediaQuery.of(context).size.width * 0.86;
    return AlertDialog(
      title: Text(_isEditing ? 'Editar producto' : 'Nuevo producto'),
      content: SizedBox(
        width: dialogWidth,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (_formError != null) ...[
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.red.shade50,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    _formError!,
                    style: TextStyle(color: Colors.red.shade700, fontSize: 12.5),
                  ),
                ),
                const SizedBox(height: 10),
              ],
            TextField(
              controller: _nameCtrl,
              decoration: InputDecoration(
                labelText: 'Nombre del producto',
                prefixIcon: const Icon(Icons.inventory_2_outlined),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<int>(
              initialValue: _selectedCategoryId,
              decoration: InputDecoration(
                labelText: 'Categoría',
                prefixIcon: const Icon(Icons.category_outlined),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              items: ProductService.defaultCategories.entries
                  .map(
                    (entry) => DropdownMenuItem<int>(
                      value: entry.key,
                      child: Text(entry.value),
                    ),
                  )
                  .toList(),
              onChanged: (value) {
                if (value != null) {
                  setState(() => _selectedCategoryId = value);
                }
              },
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _priceCtrl,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: InputDecoration(
                      labelText: 'Precio',
                      prefixText: '\$ ',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextField(
                    controller: _stockCtrl,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      labelText: 'Stock',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _imageUrlCtrl,
              onChanged: (_) => setState(() {}),
              keyboardType: TextInputType.url,
              decoration: InputDecoration(
                labelText: 'URL de imagen (Supabase)',
                hintText: 'https://...supabase.co/...',
                prefixIcon: const Icon(Icons.image_outlined),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  foregroundColor: const Color(0xFF0F766E),
                  backgroundColor: const Color(0xFFF8FAFC),
                  side: const BorderSide(color: Color(0xFFE2E8F0)),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                onPressed: (_isSaving || _isUploadingImage)
                    ? null
                    : _pickAndUploadImage,
                icon: _isUploadingImage
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Color(0xFF0F766E),
                        ),
                      )
                    : const Icon(Icons.photo_library_outlined),
                label: Text(
                  _isUploadingImage
                      ? 'Subiendo a Supabase...'
                      : 'Elegir foto de galería y subir',
                ),
              ),
            ),
            if (_imageUrlCtrl.text.trim().isNotEmpty) ...[
              const SizedBox(height: 10),
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: SizedBox(
                  height: 110,
                  child: Image.network(
                    _imageUrlCtrl.text.trim(),
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => const SizedBox.shrink(),
                  ),
                ),
              ),
            ],
          ],
        ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: (_isSaving || _isUploadingImage)
              ? null
              : () {
                  FocusScope.of(context).unfocus();
                  Navigator.pop(context);
                },
          child: const Text('Cancelar'),
        ),
        ElevatedButton(
          onPressed: (_isSaving || _isUploadingImage) ? null : _onSubmit,
          child: _isSaving
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : Text(_isEditing ? 'Guardar cambios' : 'Crear'),
        ),
      ],
    );
  }
}
