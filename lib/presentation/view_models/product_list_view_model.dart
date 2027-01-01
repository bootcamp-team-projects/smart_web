import 'package:flutter/foundation.dart';

import '../../data/models/product_model.dart';
import '../../data/repositories/product_api_repository.dart';
import '../../data/repositories/repository_contracts.dart';

class ProductListViewModel extends ChangeNotifier {
  ProductListViewModel({ProductRepositoryContract? productRepository})
    : _productRepository = productRepository ?? ProductApiRepository();

  final ProductRepositoryContract _productRepository;

  bool _isLoading = true;
  String? _errorMessage;
  String _selectedProduce = '전체';
  String _selectedVariety = '전체';
  List<ProductModel> _products = const [];
  String _query = '';
  bool _reservableOnly = false;
  String _sortOrder = '기본순';
  int _filterResetVersion = 0;

  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  String get selectedProduce => _selectedProduce;
  String get selectedVariety => _selectedVariety;
  List<ProductModel> get products => _products;
  String get searchQuery => _query;
  bool get reservableOnly => _reservableOnly;
  String get sortOrder => _sortOrder;
  int get filterResetVersion => _filterResetVersion;

  List<String> get produces {
    final values =
        _products
            .map((product) => product.produce)
            .where((produce) => produce.isNotEmpty)
            .toSet()
            .toList()
          ..sort();
    return ['전체', ...values];
  }

  /// 고른 작물의 품종만 보여 준다.
  List<String> get varieties {
    final values =
        _products
            .where(_matchesProduce)
            .map((product) => product.variety)
            .toSet()
            .toList()
          ..sort();
    return ['전체', ...values];
  }

  bool _matchesProduce(ProductModel product) =>
      _selectedProduce == '전체' || product.produce == _selectedProduce;

  List<ProductModel> get filteredProducts {
    final query = _query.trim().toLowerCase();
    final result = _products.where((product) {
      final varietyMatches = _selectedVariety == '전체' || product.variety == _selectedVariety;
      final searchMatches = [product.name, product.farmName, product.farmRegion, product.variety, product.produce]
          .any((value) => value.toLowerCase().contains(query));
      return _matchesProduce(product) && varietyMatches && searchMatches && (!_reservableOnly || product.isReservable);
    }).toList();
    if (_sortOrder == '가격 낮은순') {
      result.sort((a, b) => a.price.compareTo(b.price));
    } else if (_sortOrder == '가격 높은순') {
      result.sort((a, b) => b.price.compareTo(a.price));
    } else if (_sortOrder == '예약 가능 수량순') {
      result.sort((a, b) => b.availableKg.compareTo(a.availableKg));
    }
    return result;
  }

  int get openSlotCount =>
      _products.where((product) => product.isReservable).length;
  int get preparingCount =>
      _products.where((product) => !product.isReservable).length;
  int get lowStockCount =>
      _products.where((product) => product.isLowStock).length;

  Future<void> load() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _products = await _productRepository.fetchProducts();
    } catch (_) {
      _products = const [];
      _errorMessage = '상품 정보를 불러오지 못했습니다. 잠시 후 다시 시도해주세요.';
    }

    _isLoading = false;
    notifyListeners();
  }

  void setSearchQuery(String value) {
    _query = value;
    notifyListeners();
  }

  void setReservableOnly(bool value) {
    _reservableOnly = value;
    notifyListeners();
  }

  void setSortOrder(String value) {
    _sortOrder = value;
    notifyListeners();
  }

  void resetFilters() {
    _query = '';
    _reservableOnly = false;
    _sortOrder = '기본순';
    _selectedProduce = '전체';
    _selectedVariety = '전체';
    _filterResetVersion++;
    notifyListeners();
  }

  void selectProduce(String produce) {
    if (_selectedProduce == produce) {
      return;
    }

    _selectedProduce = produce;
    _selectedVariety = '전체';
    notifyListeners();
  }

  void selectVariety(String variety) {
    if (_selectedVariety == variety) {
      return;
    }

    _selectedVariety = variety;
    notifyListeners();
  }
}
