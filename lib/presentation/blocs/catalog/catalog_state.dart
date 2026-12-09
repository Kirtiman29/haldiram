import 'package:equatable/equatable.dart';
import '../../../domain/models/category.dart';
import '../../../domain/models/product.dart';

enum CatalogStatus { initial, loading, loaded, error }

class CatalogState extends Equatable {
  final CatalogStatus status;
  final List<CategoryModel> categories;
  final List<ProductModel> products;
  final String selectedCategoryId;
  final String searchQuery;
  final bool vegOnly;
  final Set<String> favoriteIds;
  final String? errorMessage;

  const CatalogState({
    this.status = CatalogStatus.initial,
    this.categories = const [],
    this.products = const [],
    this.selectedCategoryId = 'all',
    this.searchQuery = '',
    this.vegOnly = true,
    this.favoriteIds = const {'kaju-katli', 'aloo-bhujia'},
    this.errorMessage,
  });

  List<ProductModel> get filteredProducts {
    var list = products;
    if (selectedCategoryId != 'all') {
      list = list.where((p) => p.categoryId == selectedCategoryId).toList();
    }
    if (searchQuery.isNotEmpty) {
      final q = searchQuery.toLowerCase();
      list = list.where((p) =>
          p.name.toLowerCase().contains(q) ||
          p.hindiName.contains(q) ||
          p.description.toLowerCase().contains(q)).toList();
    }
    return list;
  }

  List<ProductModel> get favoriteProducts {
    return products.where((p) => favoriteIds.contains(p.id)).toList();
  }

  bool isFavorite(String productId) => favoriteIds.contains(productId);

  CatalogState copyWith({
    CatalogStatus? status,
    List<CategoryModel>? categories,
    List<ProductModel>? products,
    String? selectedCategoryId,
    String? searchQuery,
    bool? vegOnly,
    Set<String>? favoriteIds,
    String? errorMessage,
  }) {
    return CatalogState(
      status: status ?? this.status,
      categories: categories ?? this.categories,
      products: products ?? this.products,
      selectedCategoryId: selectedCategoryId ?? this.selectedCategoryId,
      searchQuery: searchQuery ?? this.searchQuery,
      vegOnly: vegOnly ?? this.vegOnly,
      favoriteIds: favoriteIds ?? this.favoriteIds,
      errorMessage: errorMessage ?? this.errorMessage,
    );
  }

  @override
  List<Object?> get props => [
        status,
        categories,
        products,
        selectedCategoryId,
        searchQuery,
        vegOnly,
        favoriteIds,
        errorMessage,
      ];
}
