import 'package:flutter/material.dart';
import '../models/product.dart';

class ProductCard extends StatelessWidget {
  final Product product;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;
  final VoidCallback? onTap;

  const ProductCard({
    super.key,
    required this.product,
    this.onEdit,
    this.onDelete,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // صورة المنتج
            _buildProductImage(),

            // محتوى البطاقة
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // نوع البطاقة
                  _buildProductType(),
                  const SizedBox(height: 8),

                  // اسم المنتج
                  _buildProductName(),
                  const SizedBox(height: 8),

                  // تفاصيل المنتج
                  _buildProductDescription(),
                  const SizedBox(height: 12),

                  // الأسعار
                  _buildPriceSection(),
                  const SizedBox(height: 16),

                  // أزرار التعديل والحذف
                  _buildActionButtons(),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildProductImage() {
    return Container(
      height: 200,
      width: double.infinity,
      decoration: BoxDecoration(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(12)),
        color: Colors.grey[200],
      ),
      child: ClipRRect(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(12)),
        child: _getProductImage(),
      ),
    );
  }

  Widget _getProductImage() {
    // أولوية للصورة المحلية
    if (product.localImage != null) {
      return Image.file(
        product.localImage!,
        fit: BoxFit.cover,
        errorBuilder: (context, error, stackTrace) {
          return _buildPlaceholderImage();
        },
      );
    }

    // ثم الصورة من الشبكة
    if (product.imageUrl.isNotEmpty) {
      return Image.network(
        product.imageUrl,
        fit: BoxFit.cover,
        errorBuilder: (context, error, stackTrace) {
          return _buildPlaceholderImage();
        },
      );
    }

    // أخيراً الصورة الافتراضية
    return _buildPlaceholderImage();
  }

  Widget _buildPlaceholderImage() {
    return Container(
      color: Colors.grey[300],
      child: const Center(
        child: Icon(Icons.image, size: 64, color: Colors.grey),
      ),
    );
  }

  Widget _buildProductType() {
    Color typeColor;
    IconData typeIcon;

    switch (product.type) {
      case ProductType.post:
        typeColor = Colors.purple;
        typeIcon = Icons.article;
        break;
      case ProductType.product:
        typeColor = Colors.blue;
        typeIcon = Icons.shopping_bag;
        break;
      case ProductType.service:
        typeColor = Colors.green;
        typeIcon = Icons.build;
        break;
      case ProductType.offer:
        typeColor = Colors.orange;
        typeIcon = Icons.local_offer;
        break;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: typeColor.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: typeColor.withOpacity(0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(typeIcon, size: 16, color: typeColor),
          const SizedBox(width: 4),
          Text(
            product.type.displayName,
            style: TextStyle(
              color: typeColor,
              fontWeight: FontWeight.bold,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProductName() {
    return Text(
      product.name,
      style: const TextStyle(
        fontSize: 18,
        fontWeight: FontWeight.bold,
        color: Colors.black87,
      ),
      maxLines: 2,
      overflow: TextOverflow.ellipsis,
    );
  }

  Widget _buildProductDescription() {
    return Text(
      product.description,
      style: TextStyle(fontSize: 14, color: Colors.grey[600], height: 1.4),
      maxLines: 3,
      overflow: TextOverflow.ellipsis,
    );
  }

  Widget _buildPriceSection() {
    // للبوستات، لا نعرض السعر
    if (product.type == ProductType.post) {
      return const SizedBox.shrink();
    }

    return Row(
      children: [
        // السعر الأصلي
        Text(
          '${product.originalPrice.toStringAsFixed(0)} ر.س',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: product.hasDiscount ? Colors.grey[500] : Colors.green,
            decoration: product.hasDiscount ? TextDecoration.lineThrough : null,
          ),
        ),

        if (product.hasDiscount) ...[
          const SizedBox(width: 8),
          // السعر بعد الخصم
          Text(
            '${product.discountedPrice!.toStringAsFixed(0)} ر.س',
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Colors.green,
            ),
          ),
          const SizedBox(width: 8),
          // نسبة الخصم
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            decoration: BoxDecoration(
              color: Colors.red,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              '-${product.discountPercentage.toStringAsFixed(0)}%',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 12,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildActionButtons() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        // زر التعديل
        IconButton(
          onPressed: onEdit,
          icon: const Icon(Icons.edit),
          color: Colors.blue,
          tooltip: 'تعديل',
        ),
        // زر الحذف
        IconButton(
          onPressed: onDelete,
          icon: const Icon(Icons.delete),
          color: Colors.red,
          tooltip: 'حذف',
        ),
      ],
    );
  }
}
