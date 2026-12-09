import '../../domain/models/category.dart';
import '../../domain/models/product.dart';
import '../../domain/repositories/product_repository.dart';
import '../datasources/haldiram_remote_data_source.dart';
import '../datasources/mock_haldiram_data.dart';

class ProductRepositoryImpl implements ProductRepository {
  final HaldiramRemoteDataSource remoteDataSource;
  List<ProductModel>? _cachedRemoteProducts;
  List<CategoryModel>? _cachedRemoteCategories;
  String? _cachedStoreCode;

  ProductRepositoryImpl({HaldiramRemoteDataSource? dataSource})
      : remoteDataSource = dataSource ?? HaldiramRemoteDataSourceImpl();

  void _invalidateCacheIfStoreChanged(String? storeCode) {
    if (storeCode != null && storeCode.isNotEmpty && storeCode != _cachedStoreCode) {
      _cachedRemoteProducts = null;
      _cachedRemoteCategories = null;
      _cachedStoreCode = storeCode;
    }
  }

  Future<List<ProductModel>> _getAllProducts({String? storeCode}) async {
    _invalidateCacheIfStoreChanged(storeCode);
    if (_cachedRemoteProducts != null && _cachedRemoteProducts!.isNotEmpty) {
      return _cachedRemoteProducts!;
    }
    try {
      final remoteMenu = await remoteDataSource.getMenu(storeId: storeCode ?? _cachedStoreCode);
      if (remoteMenu.isNotEmpty) {
        // Return authentic products from API only - no unwanted mock data
        _cachedRemoteProducts = remoteMenu;
        return _cachedRemoteProducts!;
      }
    } catch (_) {
      // Backend offline fallback
    }
    return MockHaldiramData.products;
  }

  @override
  Future<List<CategoryModel>> getCategories({String? storeCode}) async {
    _invalidateCacheIfStoreChanged(storeCode);
    if (_cachedRemoteCategories != null && _cachedRemoteCategories!.isNotEmpty) {
      return _cachedRemoteCategories!;
    }
    try {
      final remoteCategories = await remoteDataSource.getCategories(storeId: storeCode ?? _cachedStoreCode);
      if (remoteCategories.isNotEmpty) {
        _cachedRemoteCategories = remoteCategories;
        return _cachedRemoteCategories!;
      }
    } catch (_) {
      // Backend offline fallback
    }
    return MockHaldiramData.categories;
  }

  @override
  Future<List<ProductModel>> getFeaturedProducts({String? storeCode}) async {
    final list = await _getAllProducts(storeCode: storeCode);
    final featured = list.where((p) => p.isSpecial).toList();
    if (featured.isEmpty) return list;
    return featured;
  }

  @override
  Future<List<ProductModel>> getBestsellers({String? storeCode}) async {
    final list = await _getAllProducts(storeCode: storeCode);
    final bestsellers = list.where((p) => p.isBestSeller).toList();
    if (bestsellers.isEmpty) return list.take(8).toList();
    return bestsellers;
  }

  @override
  Future<List<ProductModel>> getProductsByCategory(String categoryId, {String? storeCode}) async {
    final list = await _getAllProducts(storeCode: storeCode);
    if (categoryId == 'all') {
      return list;
    }
    return list.where((p) => p.categoryId == categoryId).toList();
  }

  @override
  Future<List<ProductModel>> searchProducts(String query, {String? storeCode}) async {
    final list = await _getAllProducts(storeCode: storeCode);
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return list;
    return list.where((p) {
      return p.name.toLowerCase().contains(q) ||
          p.hindiName.contains(q) ||
          p.description.toLowerCase().contains(q);
    }).toList();
  }

  @override
  Future<ProductModel?> getProductById(String id) async {
    final list = await _getAllProducts();
    try {
      return list.firstWhere((p) => p.id == id);
    } catch (_) {
      return null;
    }
  }

  @override
  Future<bool> toggleFavoriteRemote(String phone, String productId) async {
    try {
      final res = await remoteDataSource.toggleFavorite(phone: phone, productId: productId);
      final action = res['action']?.toString().toLowerCase();
      return action == 'favorited' || res['is_favorite'] == true;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<List<ProductModel>> getRemoteFavorites(String phone) async {
    try {
      return await remoteDataSource.getFavorites(phone: phone);
    } catch (_) {
      return [];
    }
  }
}
