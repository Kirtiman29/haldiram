import '../models/category.dart';
import '../models/product.dart';

abstract class ProductRepository {
  Future<List<CategoryModel>> getCategories({String? storeCode});
  Future<List<ProductModel>> getFeaturedProducts({String? storeCode});
  Future<List<ProductModel>> getBestsellers({String? storeCode});
  Future<List<ProductModel>> getProductsByCategory(String categoryId, {String? storeCode});
  Future<List<ProductModel>> searchProducts(String query, {String? storeCode});
  Future<ProductModel?> getProductById(String id);
  Future<bool> toggleFavoriteRemote(String phone, String productId);
  Future<List<ProductModel>> getRemoteFavorites(String phone);
}
