import 'package:flutter_test/flutter_test.dart';
import 'package:smart_web/core/utils/produce_mapper.dart';
import 'package:smart_web/data/models/harvest_slot_model.dart';
import 'package:smart_web/data/models/product_model.dart';
import 'package:smart_web/data/repositories/product_repository.dart';
import 'package:smart_web/data/repositories/repository_contracts.dart';
import 'package:smart_web/presentation/view_models/home_view_model.dart';
import 'package:smart_web/presentation/view_models/product_list_view_model.dart';

class _StockRepository implements ProductRepositoryContract {
  ProductModel _item(int id, String produce, double stock) => ProductModel(
    productId: id,
    name: produce,
    farmName: '농가',
    produce: produce,
    variety: produce,
    packageUnitKg: 1,
    price: 1000,
    harvestStartLabel: '05.01',
    harvestEndLabel: '05.02',
    availableKg: stock,
    imageUrl: '',
    openSlotCount: 1,
  );

  @override
  Future<List<ProductModel>> fetchProducts() async => [
    _item(1, '사과', 10),
    _item(2, '배', 30),
  ];
  @override
  Future<List<ProductModel>> fetchFeaturedProducts() => fetchProducts();
  @override
  Future<ProductModel> fetchProductDetail(int id) async =>
      (await fetchProducts()).firstWhere((item) => item.productId == id);
  @override
  Future<List<HarvestSlotModel>> fetchProductSlots(int id) async => const [];
}

void main() {
  test('작물 코드와 한글 값을 같은 이름으로 바꾼다', () {
    expect(produceName('APPLE'), '사과');
    expect(produceName('배'), '배');
    expect(produceName('PEACH'), '복숭아');
    expect(produceName('CHERRY_TOMATO'), '방울토마토');
    expect(produceName('자두'), '자두');
    expect(produceName('UNKNOWN'), '');
    expect(produceName(null, productName: '햇 배 5kg'), '배');
    expect(produceName(null, productName: '무료배송 상품'), '');
  });

  test('신고는 배일 때 그대로 두고, 사과로 등록된 이전 데이터만 양광으로 바꾼다', () {
    expect(varietyName('Shingo', produce: '배'), '신고');
    expect(varietyName('신고', produce: '사과'), '양광');
    expect(varietyName('Fuji', produce: '사과'), '부사');
    expect(varietyName(null, produce: '복숭아'), '복숭아');
  });

  test('작물을 고르면 그 작물의 품종만 남고, 작물을 바꾸면 품종 선택이 풀린다', () async {
    final vm = ProductListViewModel(productRepository: ProductRepository());
    await vm.load();
    expect(vm.produces, ['전체', '방울토마토', '배', '복숭아', '사과']);

    vm.selectProduce('사과');
    expect(vm.varieties, ['전체', '부사', '양광']);
    vm.selectVariety('부사');
    expect(vm.filteredProducts.every((p) => p.variety == '부사'), isTrue);

    vm.selectProduce('배');
    expect(vm.selectedVariety, '전체');
    expect(vm.filteredProducts.map((p) => p.name), ['신고 배']);

    vm.resetFilters();
    vm.setSearchQuery('복숭아');
    expect(vm.filteredProducts.map((p) => p.name), ['백도 복숭아']);
    vm.dispose();
  });

  test('대표 상품은 사과가 아니어도 잔여 수량이 가장 많은 상품이다', () async {
    final vm = HomeViewModel(productRepository: _StockRepository());
    await vm.load();
    expect(vm.representativeProduct?.produce, '배');
    vm.dispose();
  });
}
