import 'package:equatable/equatable.dart';
import '../../core/network/api_constants.dart';

class WeightOption extends Equatable {
  final String label; // e.g. "250g", "500g", "1kg"
  final double price;
  final double originalPrice;

  const WeightOption({
    required this.label,
    required this.price,
    required this.originalPrice,
  });

  factory WeightOption.fromJson(Map<String, dynamic> json) {
    final p = (json['price'] as num?)?.toDouble() ?? 0.0;
    return WeightOption(
      label: json['label']?.toString() ?? 'Standard',
      price: p,
      originalPrice: (json['original_price'] as num?)?.toDouble() ?? p,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'label': label,
      'price': price,
      'original_price': originalPrice,
    };
  }

  @override
  List<Object?> get props => [label, price, originalPrice];
}

class ProductModel extends Equatable {
  final String id;
  final String sku;
  final String name;
  final String hindiName;
  final String categoryId;
  final String description;
  final double rating;
  final int ratingCount;
  final String imageUrl;
  final bool isBestSeller;
  final bool isSpecial;
  final bool isVeg;
  final bool inStock;
  final int stockQty;
  final List<WeightOption> weightOptions;
  final int selectedWeightIndex;
  final String ingredients;
  final String shelfLife;
  final Map<String, String> nutritionalInfo;
  final bool isFavorite;

  const ProductModel({
    required this.id,
    this.sku = '',
    required this.name,
    required this.hindiName,
    required this.categoryId,
    required this.description,
    required this.rating,
    required this.ratingCount,
    required this.imageUrl,
    this.isBestSeller = false,
    this.isSpecial = false,
    this.isVeg = true,
    this.inStock = true,
    this.stockQty = 100,
    required this.weightOptions,
    this.selectedWeightIndex = 0,
    required this.ingredients,
    required this.shelfLife,
    required this.nutritionalInfo,
    this.isFavorite = false,
  });

  WeightOption get currentWeightOption =>
      weightOptions.isNotEmpty ? weightOptions[selectedWeightIndex] : const WeightOption(label: 'Standard', price: 0, originalPrice: 0);
  double get price => currentWeightOption.price;
  double get originalPrice => currentWeightOption.originalPrice;
  int get discountPercentage => originalPrice > price
      ? (((originalPrice - price) / originalPrice) * 100).round()
      : 0;

  factory ProductModel.fromJson(Map<String, dynamic> json) {
    final prodId = json['product_id']?.toString() ?? json['id']?.toString() ?? '';
    // Determine category ID from category name if needed
    String catId = json['category_id']?.toString() ?? '';
    if (catId.isEmpty && json['category'] != null) {
      final cat = json['category'].toString().toLowerCase();
      if (cat.contains('sweet') || cat.contains('mithai')) {
        catId = 'sweets';
      } else if (cat.contains('chaat')) {
        catId = 'chaat';
      } else if (cat.contains('namkeen') || cat.contains('snack')) {
        catId = 'namkeen';
      } else if (cat.contains('thali') || cat.contains('meal')) {
        catId = 'thali';
      } else if (cat.contains('beverage') || cat.contains('shake') || cat.contains('drink')) {
        catId = 'beverages';
      } else {
        catId = cat.replaceAll(RegExp(r'[^a-z0-9]+'), '_').replaceAll(RegExp(r'^_|_$'), '');
      }
    }

    // Weight options parsing or default creation
    List<WeightOption> options = [];
    if (json['weight_options'] is List && (json['weight_options'] as List).isNotEmpty) {
      options = (json['weight_options'] as List)
          .map((item) => WeightOption.fromJson(item as Map<String, dynamic>))
          .toList();
    } else {
      final basePrice = (json['unit_price'] as num?)?.toDouble() ??
          (json['price'] as num?)?.toDouble() ??
          150.0;
      final mrp = (json['mrp'] as num?)?.toDouble() ??
          (json['original_price'] as num?)?.toDouble() ??
          basePrice;
      final portion = json['portion_weight']?.toString();
      final label = portion != null && portion.isNotEmpty ? portion.toUpperCase() : 'Standard Pack';
      options = [
        WeightOption(
          label: label,
          price: basePrice,
          originalPrice: mrp > basePrice ? mrp : basePrice,
        ),
      ];
    }

    // Nutritional info mapping
    Map<String, String> nutrition = {};
    if (json['nutritional_info'] is Map) {
      (json['nutritional_info'] as Map).forEach((k, v) {
        nutrition[k.toString()] = v.toString();
      });
    } else if (json['nutritional_facts'] is Map) {
      (json['nutritional_facts'] as Map).forEach((k, v) {
        nutrition[k.toString()] = v.toString();
      });
    } else {
      if (json['calories_approx'] != null) {
        nutrition['Calories'] = '${json['calories_approx']} kcal';
      }
      if (json['spice_level'] != null) {
        nutrition['Spice Level'] = json['spice_level'].toString();
      }
      if (json['allergens'] is List) {
        nutrition['Allergens'] = (json['allergens'] as List).join(', ');
      }
      if (nutrition.isEmpty) {
        nutrition = {
          'Quality': '100% Shuddha Desi Ghee',
          'Standard': 'FSSAI Certified',
        };
      }
    }

    String imgUrl = json['image_url']?.toString() ??
        json['image']?.toString() ??
        json['img_url']?.toString() ??
        json['product_image']?.toString() ??
        '';
    if (imgUrl.isNotEmpty && imgUrl.startsWith('/')) {
      imgUrl = '${ApiConstants.baseUrl}$imgUrl';
    }

    return ProductModel(
      id: prodId,
      sku: json['sku']?.toString() ?? '',
      name: json['name']?.toString() ?? 'Haldiram Delicacy',
      hindiName: json['hindi_name']?.toString() ?? json['name']?.toString() ?? 'हल्दीराम व्यंजन',
      categoryId: catId.isNotEmpty ? catId : 'all',
      description: json['description']?.toString() ?? 'Authentic Indian Taste prepared with love and purity.',
      rating: (json['rating'] as num?)?.toDouble() ?? 4.8,
      ratingCount: (json['rating_count'] as num?)?.toInt() ?? 1250,
      imageUrl: imgUrl,
      isBestSeller: json['is_bestseller'] == true || json['is_best_seller'] == true,
      isSpecial: json['is_special'] == true,
      isVeg: json['is_veg'] as bool? ?? true,
      inStock: json['in_stock'] as bool? ?? true,
      stockQty: (json['stock_qty'] as num?)?.toInt() ?? 100,
      weightOptions: options,
      selectedWeightIndex: 0,
      ingredients: json['ingredients']?.toString() ?? 'Prepared fresh with pure desi ghee and handpicked ingredients.',
      shelfLife: json['shelf_life']?.toString() ?? 'Best before 30 days',
      nutritionalInfo: nutrition,
      isFavorite: json['is_favorite'] == true,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'sku': sku,
      'name': name,
      'hindi_name': hindiName,
      'category_id': categoryId,
      'description': description,
      'rating': rating,
      'rating_count': ratingCount,
      'image_url': imageUrl,
      'is_bestseller': isBestSeller,
      'is_special': isSpecial,
      'is_veg': isVeg,
      'in_stock': inStock,
      'stock_qty': stockQty,
      'weight_options': weightOptions.map((w) => w.toJson()).toList(),
      'ingredients': ingredients,
      'shelf_life': shelfLife,
      'nutritional_info': nutritionalInfo,
      'is_favorite': isFavorite,
    };
  }

  ProductModel copyWith({
    int? selectedWeightIndex,
    bool? isFavorite,
  }) {
    return ProductModel(
      id: id,
      sku: sku,
      name: name,
      hindiName: hindiName,
      categoryId: categoryId,
      description: description,
      rating: rating,
      ratingCount: ratingCount,
      imageUrl: imageUrl,
      isBestSeller: isBestSeller,
      isSpecial: isSpecial,
      isVeg: isVeg,
      inStock: inStock,
      stockQty: stockQty,
      weightOptions: weightOptions,
      selectedWeightIndex: selectedWeightIndex ?? this.selectedWeightIndex,
      ingredients: ingredients,
      shelfLife: shelfLife,
      nutritionalInfo: nutritionalInfo,
      isFavorite: isFavorite ?? this.isFavorite,
    );
  }

  @override
  List<Object?> get props => [
        id,
        sku,
        name,
        hindiName,
        categoryId,
        description,
        rating,
        ratingCount,
        imageUrl,
        isBestSeller,
        isSpecial,
        isVeg,
        inStock,
        stockQty,
        weightOptions,
        selectedWeightIndex,
        ingredients,
        shelfLife,
        nutritionalInfo,
        isFavorite,
      ];
}
