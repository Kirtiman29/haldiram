import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../domain/models/restaurant_outlet.dart';
import '../../../domain/repositories/outlet_repository.dart';
import '../../../domain/repositories/product_repository.dart';
import 'home_state.dart';

class HomeCubit extends Cubit<HomeState> {
  final ProductRepository productRepository;
  final OutletRepository? outletRepository;

  HomeCubit({
    required this.productRepository,
    this.outletRepository,
  }) : super(const HomeState());

  Future<void> loadHomeData({String? preferredStoreCode}) async {
    emit(state.copyWith(status: HomeStatus.loading));
    try {
      RestaurantOutletModel? activeOutlet = state.selectedOutlet;
      if (outletRepository != null) {
        try {
          final outlets = await outletRepository!.getOutlets();
          if (preferredStoreCode != null && preferredStoreCode.isNotEmpty && outlets.isNotEmpty) {
            activeOutlet = outlets.firstWhere(
              (o) => o.id == preferredStoreCode || o.storeCode == preferredStoreCode,
              orElse: () => outlets.first,
            );
          } else if (outlets.isNotEmpty) {
            activeOutlet = outlets.first;
          } else {
            activeOutlet = await outletRepository!.autoDetectNearestStore();
          }
        } catch (_) {}
      }

      final storeCode = activeOutlet?.id;
      final results = await Future.wait([
        productRepository.getCategories(storeCode: storeCode),
        productRepository.getFeaturedProducts(storeCode: storeCode),
        productRepository.getBestsellers(storeCode: storeCode),
      ]);

      emit(state.copyWith(
        status: HomeStatus.loaded,
        categories: results[0] as dynamic,
        featuredProducts: results[1] as dynamic,
        bestsellers: results[2] as dynamic,
        selectedOutlet: activeOutlet ?? state.selectedOutlet,
        deliveryLocation: activeOutlet != null ? activeOutlet.name : state.deliveryLocation,
        isStoreOnline: activeOutlet != null ? (activeOutlet.canOrder && activeOutlet.isOnline) : state.isStoreOnline,
      ));
    } catch (e) {
      emit(state.copyWith(
        status: HomeStatus.error,
        errorMessage: 'Failed to load home data: $e',
      ));
    }
  }

  Future<void> selectOutlet(RestaurantOutletModel outlet, {String? customerPhone}) async {
    emit(state.copyWith(
      selectedOutlet: outlet,
      deliveryLocation: outlet.name,
      isStoreOnline: outlet.canOrder && outlet.isOnline,
    ));

    if (outletRepository != null && customerPhone != null && customerPhone.isNotEmpty) {
      final code = outlet.storeCode.isNotEmpty ? outlet.storeCode : outlet.id;
      outletRepository!.selectStore(customerPhone, code).catchError((_) => false);
    }

    try {
      final results = await Future.wait([
        productRepository.getCategories(storeCode: outlet.id),
        productRepository.getFeaturedProducts(storeCode: outlet.id),
        productRepository.getBestsellers(storeCode: outlet.id),
      ]);
      if (!isClosed) {
        emit(state.copyWith(
          categories: results[0] as dynamic,
          featuredProducts: results[1] as dynamic,
          bestsellers: results[2] as dynamic,
        ));
      }
    } catch (_) {}
  }

  void updateLocation(String newLocation) {
    emit(state.copyWith(deliveryLocation: newLocation));
  }
}
