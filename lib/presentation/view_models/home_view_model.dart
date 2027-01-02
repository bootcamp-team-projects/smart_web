import 'package:flutter/foundation.dart';

import '../../data/models/product_model.dart';
import '../../data/repositories/product_api_repository.dart';
import '../../data/repositories/repository_contracts.dart';

class HomeViewModel extends ChangeNotifier {
  HomeViewModel({ProductRepositoryContract? productRepository})
    : _productRepository = productRepository ?? ProductApiRepository();

  final ProductRepositoryContract _productRepository;

  bool _isLoading = true;
  List<ProductModel> _products = const [];
  List<ProductModel> _featuredProducts = const [];

  bool get isLoading => _isLoading;
  List<ProductModel> get featuredProducts => _featuredProducts;
  ProductModel? get representativeProduct => _mostStocked(_products);

  Future<void> load() async {
    _isLoading = true;
    notifyListeners();

    final products = await _productRepository.fetchFeaturedProducts();
    _products = products;
    _featuredProducts = _currentMonthProducts(products);
    _isLoading = false;
    notifyListeners();
  }

  ProductModel? _mostStocked(List<ProductModel> products) {
    final reservable =
        products.where((product) => product.isReservable).toList()
          ..sort((a, b) => b.availableKg.compareTo(a.availableKg));

    return reservable.isEmpty ? null : reservable.first;
  }

  List<ProductModel> _currentMonthProducts(List<ProductModel> products) {
    final now = DateTime.now();
    final filtered =
        products
            .where(
              (product) => _monthOf(product.harvestStartLabel) == now.month,
            )
            .toList()
          ..sort((a, b) {
            final aDay = _dayOf(a.harvestStartLabel);
            final bDay = _dayOf(b.harvestStartLabel);
            return aDay.compareTo(bDay);
          });

    return filtered.take(3).toList(growable: false);
  }

  int? _monthOf(String label) {
    final parts = label.split('.');
    if (parts.length < 2) {
      return null;
    }
    return int.tryParse(parts.first);
  }

  int _dayOf(String label) {
    final parts = label.split('.');
    if (parts.length < 2) {
      return 0;
    }
    return int.tryParse(parts[1]) ?? 0;
  }
}
