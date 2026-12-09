import 'package:equatable/equatable.dart';
import '../../../domain/models/category.dart';
import '../../../domain/models/product.dart';
import '../../../domain/models/restaurant_outlet.dart';

enum HomeStatus { initial, loading, loaded, error }

class HomeState extends Equatable {
  final HomeStatus status;
  final List<CategoryModel> categories;
  final List<ProductModel> featuredProducts;
  final List<ProductModel> bestsellers;
  final String deliveryLocation;
  final RestaurantOutletModel? selectedOutlet;
  final bool isStoreOnline;
  final String? errorMessage;

  const HomeState({
    this.status = HomeStatus.initial,
    this.categories = const [],
    this.featuredProducts = const [],
    this.bestsellers = const [],
    this.deliveryLocation = 'Connaught Place, New Delhi',
    this.selectedOutlet,
    this.isStoreOnline = true,
    this.errorMessage,
  });

  HomeState copyWith({
    HomeStatus? status,
    List<CategoryModel>? categories,
    List<ProductModel>? featuredProducts,
    List<ProductModel>? bestsellers,
    String? deliveryLocation,
    RestaurantOutletModel? selectedOutlet,
    bool? isStoreOnline,
    String? errorMessage,
  }) {
    return HomeState(
      status: status ?? this.status,
      categories: categories ?? this.categories,
      featuredProducts: featuredProducts ?? this.featuredProducts,
      bestsellers: bestsellers ?? this.bestsellers,
      deliveryLocation: deliveryLocation ?? this.deliveryLocation,
      selectedOutlet: selectedOutlet ?? this.selectedOutlet,
      isStoreOnline: isStoreOnline ?? this.isStoreOnline,
      errorMessage: errorMessage ?? this.errorMessage,
    );
  }

  @override
  List<Object?> get props => [
        status,
        categories,
        featuredProducts,
        bestsellers,
        deliveryLocation,
        selectedOutlet,
        isStoreOnline,
        errorMessage,
      ];
}
