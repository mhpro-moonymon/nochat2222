import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:io';
import '../models/product.dart';
import '../widgets/product_card.dart';
import '../services/api_service.dart';

class ServicesProductsScreen extends StatefulWidget {
  final ProductType? initialFilter;
  final String? targetUserId; // معرف المستخدم المستهدف (للقراءة فقط)
  final String? targetUserName; // اسم المستخدم المستهدف

  const ServicesProductsScreen({
    super.key,
    this.initialFilter,
    this.targetUserId,
    this.targetUserName,
  });

  @override
  State<ServicesProductsScreen> createState() => _ServicesProductsScreenState();
}

class _ServicesProductsScreenState extends State<ServicesProductsScreen> {
  ProductType? _selectedFilter;
  List<Product> _products = [];
  bool _isLoading = false;
  final ImagePicker _picker = ImagePicker();

  @override
  void initState() {
    super.initState();
    // تعيين الفلتر الأولي إذا تم تمريره
    if (widget.initialFilter != null) {
      _selectedFilter = widget.initialFilter;
    }
    _loadProducts();
  }

  Future<void> _loadProducts() async {
    setState(() {
      _isLoading = true;
    });

    try {
      List<Map<String, dynamic>> productsData;

      // إذا كان هناك مستخدم مستهدف، اجلب منتجاته فقط
      if (widget.targetUserId != null && widget.initialFilter != null) {
        productsData = await ApiService.instance.getUserProductsByType(
          int.parse(widget.targetUserId!),
          widget.initialFilter.toString().split('.').last,
        );
      } else {
        // جلب منتجات المستخدم الحالي
        productsData = await ApiService.instance.getProducts();
      }

      final products = productsData
          .map((data) => Product.fromJson(data))
          .toList();

      setState(() {
        _products = products;
        _isLoading = false;
      });
    } catch (e) {
      print('خطأ في جلب المنتجات: $e');
      setState(() {
        _products = _getSampleProducts(); // fallback to sample data
        _isLoading = false;
      });
    }
  }

  List<Product> _getSampleProducts() {
    return [
      Product(
        id: '1',
        name: 'نصائح لتطوير التطبيقات',
        description:
            'مجموعة من النصائح والممارسات الجيدة لتطوير التطبيقات بكفاءة عالية',
        imageUrl: '',
        localImage: null,
        originalPrice: 0,
        type: ProductType.post,
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      ),
      Product(
        id: '2',
        name: 'تطبيق ويب متقدم',
        description:
            'تطوير تطبيق ويب متقدم باستخدام أحدث التقنيات مع واجهة مستخدم عصرية',
        imageUrl: '',
        localImage: null,
        originalPrice: 5000,
        discountedPrice: 3500,
        type: ProductType.service,
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      ),
      Product(
        id: '3',
        name: 'هاتف ذكي جديد',
        description: 'هاتف ذكي بمواصفات عالية وكاميرا متطورة',
        imageUrl: '',
        localImage: null,
        originalPrice: 2500,
        type: ProductType.product,
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      ),
      Product(
        id: '4',
        name: 'عرض خاص - حزمة تطوير',
        description: 'عرض خاص يشمل تطوير موقع وتطبيق جوال مع صيانة لمدة سنة',
        imageUrl: '',
        localImage: null,
        originalPrice: 15000,
        discountedPrice: 10000,
        type: ProductType.offer,
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      ),
      Product(
        id: '5',
        name: 'خدمة استشارات تقنية',
        description: 'استشارات تقنية متخصصة في تطوير البرمجيات والحلول التقنية',
        imageUrl: '',
        localImage: null,
        originalPrice: 500,
        type: ProductType.service,
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      ),
      Product(
        id: '6',
        name: 'لابتوب للألعاب',
        description: 'لابتوب عالي الأداء مناسب للألعاب والتطوير',
        imageUrl: '',
        localImage: null,
        originalPrice: 8000,
        discountedPrice: 6500,
        type: ProductType.product,
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      ),
    ];
  }

  List<Product> get _filteredProducts {
    if (_selectedFilter == null) {
      return _products;
    }
    return _products
        .where((product) => product.type == _selectedFilter)
        .toList();
  }

  Future<File?> _pickImage() async {
    try {
      final XFile? image = await _picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 800,
        maxHeight: 800,
        imageQuality: 70,
      );

      if (image != null) {
        return File(image.path);
      }
    } catch (e) {
      print('خطأ في اختيار الصورة: $e');
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.targetUserId != null
              ? '${widget.targetUserName ?? 'المستخدم'} - ${widget.initialFilter?.displayName ?? 'الخدمات والمنتجات'}'
              : 'الخدمات والمنتجات',
        ),
        backgroundColor: Colors.blue,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: Column(
        children: [
          // أزرار التصفية (مخفية في وضع القراءة فقط)
          if (widget.targetUserId == null) _buildFilterButtons(),

          // قائمة المنتجات
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _filteredProducts.isEmpty
                ? _buildEmptyState()
                : _buildProductsList(),
          ),
        ],
      ),
      floatingActionButton: widget.targetUserId == null
          ? FloatingActionButton(
              onPressed: _addNewProduct,
              backgroundColor: Colors.blue,
              child: const Icon(Icons.add, color: Colors.white),
            )
          : null,
    );
  }

  Widget _buildFilterButtons() {
    return Container(
      padding: const EdgeInsets.all(16),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            _buildFilterButton('الكل', null),
            const SizedBox(width: 8),
            _buildFilterButton('بوست', ProductType.post),
            const SizedBox(width: 8),
            _buildFilterButton('منتجات', ProductType.product),
            const SizedBox(width: 8),
            _buildFilterButton('خدمات', ProductType.service),
            const SizedBox(width: 8),
            _buildFilterButton('عروض', ProductType.offer),
          ],
        ),
      ),
    );
  }

  Widget _buildFilterButton(String label, ProductType? type) {
    final isSelected = _selectedFilter == type;

    return GestureDetector(
      onTap: () {
        setState(() {
          _selectedFilter = type;
        });
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? Colors.blue : Colors.grey[200],
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected ? Colors.blue : Colors.grey[300]!,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: isSelected ? Colors.white : Colors.black87,
            fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
          ),
        ),
      ),
    );
  }

  Widget _buildProductsList() {
    return RefreshIndicator(
      onRefresh: () async {
        _loadProducts();
      },
      child: ListView.builder(
        padding: const EdgeInsets.only(bottom: 80),
        itemCount: _filteredProducts.length,
        itemBuilder: (context, index) {
          final product = _filteredProducts[index];
          return ProductCard(
            product: product,
            onEdit: widget.targetUserId == null
                ? () => _editProduct(product)
                : null,
            onDelete: widget.targetUserId == null
                ? () => _deleteProduct(product)
                : null,
            onTap: () => _viewProduct(product),
          );
        },
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.inventory_2_outlined, size: 80, color: Colors.grey[400]),
          const SizedBox(height: 16),
          Text(
            _selectedFilter == null
                ? 'لا توجد منتجات أو خدمات'
                : 'لا توجد ${_selectedFilter!.displayName}',
            style: TextStyle(fontSize: 18, color: Colors.grey[600]),
          ),
          const SizedBox(height: 8),
          Text(
            'اضغط على + لإضافة عنصر جديد',
            style: TextStyle(fontSize: 14, color: Colors.grey[500]),
          ),
        ],
      ),
    );
  }

  void _addNewProduct() {
    _showProductDialog();
  }

  void _editProduct(Product product) {
    _showProductDialog(product: product);
  }

  void _viewProduct(Product product) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(product.name),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('النوع: ${product.type.displayName}'),
            const SizedBox(height: 8),
            Text('الوصف: ${product.description}'),
            const SizedBox(height: 8),
            Text('السعر: ${product.originalPrice.toStringAsFixed(0)} ر.س'),
            if (product.hasDiscount) ...[
              const SizedBox(height: 4),
              Text(
                'السعر بعد الخصم: ${product.discountedPrice!.toStringAsFixed(0)} ر.س',
              ),
            ],
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('إغلاق'),
          ),
        ],
      ),
    );
  }

  void _deleteProduct(Product product) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('تأكيد الحذف'),
        content: Text('هل أنت متأكد من حذف "${product.name}"؟'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('إلغاء'),
          ),
          TextButton(
            onPressed: () async {
              Navigator.pop(context);

              try {
                final success = await ApiService.instance.deleteProduct(
                  int.parse(product.id),
                );
                if (success) {
                  setState(() {
                    _products.removeWhere((p) => p.id == product.id);
                  });
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('تم حذف العنصر بنجاح'),
                      backgroundColor: Colors.green,
                    ),
                  );
                } else {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('فشل في حذف العنصر'),
                      backgroundColor: Colors.red,
                    ),
                  );
                }
              } catch (e) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('خطأ في حذف العنصر: $e'),
                    backgroundColor: Colors.red,
                  ),
                );
              }
            },
            child: const Text('حذف', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }

  void _showProductDialog({Product? product}) {
    final isEditing = product != null;
    final nameController = TextEditingController(text: product?.name ?? '');
    final descriptionController = TextEditingController(
      text: product?.description ?? '',
    );
    final originalPriceController = TextEditingController(
      text: product?.originalPrice.toString() ?? '',
    );
    final discountedPriceController = TextEditingController(
      text: product?.discountedPrice?.toString() ?? '',
    );
    final imageUrlController = TextEditingController(
      text: product?.imageUrl ?? '',
    );
    ProductType selectedType = product?.type ?? ProductType.post;
    File? selectedImage = product?.localImage;

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(isEditing ? 'تعديل العنصر' : 'إضافة عنصر جديد'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // اختيار الصورة
                _buildImageSelector(selectedImage, (image) {
                  setDialogState(() {
                    selectedImage = image;
                  });
                }),
                const SizedBox(height: 16),

                // رابط الصورة (اختياري)
                TextField(
                  controller: imageUrlController,
                  decoration: const InputDecoration(
                    labelText: 'رابط الصورة (اختياري)',
                    border: OutlineInputBorder(),
                    hintText: 'https://example.com/image.jpg',
                  ),
                ),
                const SizedBox(height: 16),

                // نوع العنصر
                DropdownButtonFormField<ProductType>(
                  initialValue: selectedType,
                  decoration: const InputDecoration(
                    labelText: 'نوع العنصر',
                    border: OutlineInputBorder(),
                  ),
                  items: ProductType.values.map((type) {
                    return DropdownMenuItem(
                      value: type,
                      child: Text(type.displayName),
                    );
                  }).toList(),
                  onChanged: (value) {
                    setDialogState(() {
                      selectedType = value!;
                    });
                  },
                ),
                const SizedBox(height: 16),

                // اسم العنصر
                TextField(
                  controller: nameController,
                  decoration: const InputDecoration(
                    labelText: 'اسم العنصر',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 16),

                // وصف العنصر
                TextField(
                  controller: descriptionController,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    labelText: 'وصف العنصر',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 16),

                // السعر الأصلي (اختياري للبوستات)
                if (selectedType != ProductType.post) ...[
                  TextField(
                    controller: originalPriceController,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'السعر الأصلي (ر.س)',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // السعر بعد الخصم
                  TextField(
                    controller: discountedPriceController,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'السعر بعد الخصم (ر.س) - اختياري',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ],
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('إلغاء'),
            ),
            ElevatedButton(
              onPressed: () async {
                // التحقق من صحة البيانات
                bool isValid =
                    nameController.text.isNotEmpty &&
                    descriptionController.text.isNotEmpty;

                // السعر مطلوب فقط إذا لم يكن بوست
                if (selectedType != ProductType.post) {
                  isValid = isValid && originalPriceController.text.isNotEmpty;
                }

                if (isValid) {
                  // رفع الصورة أولاً إذا كانت موجودة
                  String? uploadedImageUrl = imageUrlController.text;
                  if (selectedImage != null) {
                    try {
                      uploadedImageUrl = await ApiService.instance.uploadImage(
                        selectedImage!,
                      );
                      if (uploadedImageUrl == null) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('فشل في رفع الصورة'),
                            backgroundColor: Colors.red,
                          ),
                        );
                        return;
                      }
                    } catch (e) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('خطأ في رفع الصورة: $e'),
                          backgroundColor: Colors.red,
                        ),
                      );
                      return;
                    }
                  }

                  final productData = {
                    'name': nameController.text,
                    'description': descriptionController.text,
                    'image_url': uploadedImageUrl,
                    'original_price': selectedType == ProductType.post
                        ? 0.0
                        : double.parse(originalPriceController.text),
                    'discounted_price': selectedType == ProductType.post
                        ? null
                        : (discountedPriceController.text.isNotEmpty
                              ? double.parse(discountedPriceController.text)
                              : null),
                    'type': selectedType.toString().split('.').last,
                  };

                  try {
                    Map<String, dynamic>? result;
                    if (isEditing) {
                      result = await ApiService.instance.updateProduct(
                        int.parse(product.id),
                        productData,
                      );
                    } else {
                      result = await ApiService.instance.createProduct(
                        productData,
                      );
                    }

                    if (result != null) {
                      final newProduct = Product.fromJson(result).copyWith(
                        localImage: selectedImage, // حفظ الصورة المحلية
                      );
                      setState(() {
                        if (isEditing) {
                          final index = _products.indexWhere(
                            (p) => p.id == product.id,
                          );
                          if (index != -1) {
                            _products[index] = newProduct;
                          }
                        } else {
                          _products.add(newProduct);
                        }
                      });

                      Navigator.pop(context);
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            isEditing
                                ? 'تم تحديث العنصر بنجاح'
                                : 'تم إضافة العنصر بنجاح',
                          ),
                          backgroundColor: Colors.green,
                        ),
                      );
                    } else {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            isEditing
                                ? 'فشل في تحديث العنصر'
                                : 'فشل في إضافة العنصر',
                          ),
                          backgroundColor: Colors.red,
                        ),
                      );
                    }
                  } catch (e) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('خطأ: $e'),
                        backgroundColor: Colors.red,
                      ),
                    );
                  }
                }
              },
              child: Text(isEditing ? 'تحديث' : 'إضافة'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildImageSelector(
    File? selectedImage,
    Function(File?) onImageSelected,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'صورة المنتج',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        GestureDetector(
          onTap: () async {
            final image = await _pickImage();
            if (image != null) {
              onImageSelected(image);
            }
          },
          child: Container(
            height: 120,
            width: double.infinity,
            decoration: BoxDecoration(
              border: Border.all(color: Colors.grey[300]!),
              borderRadius: BorderRadius.circular(8),
            ),
            child: selectedImage != null
                ? ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: Image.file(selectedImage, fit: BoxFit.cover),
                  )
                : Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.add_photo_alternate,
                        size: 40,
                        color: Colors.grey[400],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'اضغط لاختيار صورة من المعرض',
                        style: TextStyle(color: Colors.grey[600], fontSize: 14),
                      ),
                    ],
                  ),
          ),
        ),
        if (selectedImage != null) ...[
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: () async {
                    final image = await _pickImage();
                    if (image != null) {
                      onImageSelected(image);
                    }
                  },
                  icon: const Icon(Icons.edit, size: 16),
                  label: const Text('تغيير الصورة'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.blue,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 8),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              ElevatedButton.icon(
                onPressed: () {
                  onImageSelected(null);
                },
                icon: const Icon(Icons.delete, size: 16),
                label: const Text('حذف'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.red,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 8),
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }
}
