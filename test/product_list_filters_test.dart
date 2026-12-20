import 'package:flutter_test/flutter_test.dart';
import '../lib/data/models/product_model.dart';
import '../lib/data/models/harvest_slot_model.dart';
import '../lib/data/repositories/repository_contracts.dart';
import '../lib/presentation/view_models/product_list_view_model.dart';

ProductModel product(int id, String name, String region, String variety, int price, double stock, int slots) =>
    ProductModel(productId: id, name: name, farmName: '테스트 농가', farmRegion: region,
      variety: variety, packageUnitKg: 2, price: price, harvestStartLabel: '10월',
      harvestEndLabel: '11월', availableKg: stock, imageUrl: '', openSlotCount: slots);

class TestRepository implements ProductRepositoryContract {
  final items = [
    product(1, '부사', '청송', '부사', 20000, 10, 1),
    product(2, '홍로', '의성', '홍로', 10000, 20, 1),
    product(3, '양광', '청송', '양광', 15000, 0, 0),
  ];
  @override
  Future<List<ProductModel>> fetchProducts() async => items;
  @override
  Future<List<ProductModel>> fetchFeaturedProducts() async => items;
  @override
  Future<ProductModel> fetchProductDetail(int id) async => items.firstWhere((item) => item.productId == id);
  @override
  Future<List<HarvestSlotModel>> fetchProductSlots(int id) async => [];
}

void main() {
  test('original order, search, availability, sorting, variety, reset', () async {
    final vm = ProductListViewModel(productRepository: TestRepository());
    await vm.load();
    expect(vm.filteredProducts.map((p) => p.productId), [1, 2, 3]);
    vm.setSearchQuery(' 청송 ');
    expect(vm.filteredProducts.map((p) => p.productId), [1, 3]);
    vm.setReservableOnly(true);
    expect(vm.filteredProducts.map((p) => p.productId), [1]);
    vm.resetFilters();
    vm.setSortOrder('가격 낮은순');
    expect(vm.filteredProducts.map((p) => p.productId), [2, 3, 1]);
    vm.selectVariety('양광');
    expect(vm.filteredProducts.map((p) => p.productId), [3]);
    vm.resetFilters();
    expect(vm.filteredProducts.map((p) => p.productId), [1, 2, 3]);
    vm.dispose();
  });
}
