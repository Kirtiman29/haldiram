import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../domain/repositories/product_repository.dart';
import 'catalog_state.dart';

class CatalogCubit extends Cubit<CatalogState> {
  final ProductRepository productRepository;

  static const _kPersistedFavoritesKey = 'haldiram_favorites_cache_v1';

  CatalogCubit({required this.productRepository})
      : super(const CatalogState());

  Future<void> loadCatalog({String? initialCategoryId, String? storeCode}) async {
    emit(state.copyWith(
      status: CatalogStatus.loading,
      selectedCategoryId: initialCategoryId ?? state.selectedCategoryId,
    ));
    try {
      final categories = await productRepository.getCategories(storeCode: storeCode);
      final products = await productRepository.getProductsByCategory('all', storeCode: storeCode);
      final initialFavs = products.where((p) => p.isFavorite).map((p) => p.id).toSet();
      emit(state.copyWith(
        status: CatalogStatus.loaded,
        categories: categories,
        products: products,
        favoriteIds: {...state.favoriteIds, ...initialFavs},
      ));

      // Asynchronously restore saved favorites from SharedPreferences
      SharedPreferences.getInstance().then((prefs) {
        final savedFavs = prefs.getStringList(_kPersistedFavoritesKey);
        if (savedFavs != null && savedFavs.isNotEmpty && !isClosed) {
          emit(state.copyWith(
            favoriteIds: {...state.favoriteIds, ...savedFavs},
          ));
        }
      }).catchError((_) {});
    } catch (e) {
      emit(state.copyWith(
        status: CatalogStatus.error,
        errorMessage: 'Failed to load menu: $e',
      ));
    }
  }

  Future<void> syncFavoritesFromRemote(String phone) async {
    if (phone.isEmpty) return;
    try {
      final remoteFavs = await productRepository.getRemoteFavorites(phone);
      if (remoteFavs.isNotEmpty && !isClosed) {
        final remoteIds = remoteFavs.map((p) => p.id).where((id) => id.isNotEmpty).toSet();
        final merged = {...state.favoriteIds, ...remoteIds};
        emit(state.copyWith(favoriteIds: merged));
        final prefs = await SharedPreferences.getInstance();
        await prefs.setStringList(_kPersistedFavoritesKey, merged.toList());
      }
    } catch (_) {}
  }

  void selectCategory(String categoryId) {
    emit(state.copyWith(selectedCategoryId: categoryId));
  }

  void search(String query) {
    emit(state.copyWith(searchQuery: query));
  }

  void toggleVegOnly() {
    emit(state.copyWith(vegOnly: !state.vegOnly));
  }

  void toggleFavorite(String productId, [String? customerPhone]) {
    final updated = Set<String>.from(state.favoriteIds);
    if (updated.contains(productId)) {
      updated.remove(productId);
    } else {
      updated.add(productId);
    }
    emit(state.copyWith(favoriteIds: updated));

    SharedPreferences.getInstance().then((prefs) {
      prefs.setStringList(_kPersistedFavoritesKey, updated.toList());
    }).catchError((_) {});

    if (customerPhone != null && customerPhone.isNotEmpty) {
      productRepository.toggleFavoriteRemote(customerPhone, productId).catchError((_) => false);
    }
  }
}
