import '../../core/api/api_client.dart';
import '../../core/utils/produce_mapper.dart';
import '../models/harvest_slot_model.dart';
import '../models/product_model.dart';
import 'repository_contracts.dart';

class ProductApiRepository implements ProductRepositoryContract {
  ProductApiRepository({ApiClient? apiClient})
    : _apiClient = apiClient ?? ApiClient();

  final ApiClient _apiClient;

  @override
  Future<List<ProductModel>> fetchProducts() async {
    final products = await _apiClient.getData<List<Map<String, dynamic>>>(
      '/products',
      parser: _parseProductMaps,
    );
    return Future.wait(products.map(_productWithFirstSlotFromJson));
  }

  @override
  Future<List<ProductModel>> fetchFeaturedProducts() async {
    final products = await _apiClient.getData<List<Map<String, dynamic>>>(
      '/products',
      queryParameters: const {'featured': 'true'},
      parser: _parseProductMaps,
    );
    return Future.wait(products.map(_productWithFirstSlotFromJson));
  }

  @override
  Future<ProductModel> fetchProductDetail(int productId) async {
    final product = await _apiClient.getData<Map<String, dynamic>>(
      '/products/$productId',
      parser: (data) => data as Map<String, dynamic>,
    );
    final slots = await fetchProductSlots(productId);
    return _productFromJson(
      product,
      slots.isEmpty ? null : slots.first,
      slots.length,
    );
  }

  @override
  Future<List<HarvestSlotModel>> fetchProductSlots(int productId) {
    return _apiClient.getData<List<HarvestSlotModel>>(
      '/products/$productId/slots',
      parser: _parseSlots,
    );
  }

  List<Map<String, dynamic>> _parseProductMaps(Object? data) {
    final items = data as List<dynamic>? ?? const [];
    return items.whereType<Map<String, dynamic>>().toList(growable: false);
  }

  Future<ProductModel> _productWithFirstSlotFromJson(
    Map<String, dynamic> json,
  ) async {
    final productId = _asInt(json['product_id']);
    final slots = await fetchProductSlots(productId);
    return _productFromJson(
      json,
      slots.isEmpty ? null : slots.first,
      slots.length,
    );
  }

  List<HarvestSlotModel> _parseSlots(Object? data) {
    final items = data as List<dynamic>? ?? const [];
    return items
        .whereType<Map<String, dynamic>>()
        .map(_slotFromJson)
        .toList(growable: false);
  }

  ProductModel _productFromJson(
    Map<String, dynamic> json, [
    HarvestSlotModel? firstSlot,
    int? fetchedOpenSlotCount,
  ]) {
    final openSlotCount =
        fetchedOpenSlotCount ?? _asInt(json['open_slot_count']);
    return ProductModel(
      productId: _asInt(json['product_id']),
      name: _productName(json),
      farmName: _farmString(json, 'farm_name', fallback: '농장 정보 확인 중'),
      farmRegion: _farmString(json, 'farm_region'),
      farmAddress: _farmString(json, 'farm_address'),
      farmImageUrl: _mediaUrl(_farmString(json, 'farm_image_url')),
      farmDescription: _farmString(json, 'farm_description'),
      deliveryPolicy: _farmString(json, 'delivery_policy'),
      returnPolicy: _farmString(json, 'return_policy'),
      produce: _produce(json),
      variety: varietyName(json['variety'], produce: _produce(json)),
      packageUnitKg: _asDouble(json['package_unit_kg']),
      price:
          firstSlot?.confirmedPrice ??
          _asInt(json['min_open_slot_price'] ?? json['base_price']),
      harvestStartLabel: firstSlot?.harvestStartLabel ?? '',
      harvestEndLabel: firstSlot?.harvestEndLabel ?? '',
      availableKg: firstSlot?.availableKg ?? _asDouble(json['available_kg']),
      imageUrl: _imageUrl(
        json['image_url'] ?? _farmValue(json, 'farm_image_url'),
        produce: _produce(json),
      ),
      productDescription: json['product_description']?.toString().trim() ?? '',
      openSlotCount: firstSlot == null
          ? openSlotCount
          : openSlotCount < 1
          ? 1
          : openSlotCount,
    );
  }

  HarvestSlotModel _slotFromJson(Map<String, dynamic> json) {
    return HarvestSlotModel(
      slotId: _asInt(json['slot_id']),
      productId: _asInt(json['product_id']),
      harvestStartLabel: _dateLabel(json['confirmed_harvest_start']),
      harvestEndLabel: _dateLabel(json['confirmed_harvest_end']),
      confirmedPrice: _asInt(json['confirmed_price']),
      confirmedReservableKg: _asDouble(json['confirmed_reservable_kg']),
      availableKg: _asDouble(json['available_kg']),
      customerNotice:
          json['customer_notice']?.toString() ??
          '수확 일정은 기상과 생육 상황에 따라 조정될 수 있습니다.',
      slotStatus: json['slot_status']?.toString() ?? 'OPEN',
    );
  }

  String _produce(Map<String, dynamic> json) => produceName(
    json['fruit_type'],
    productName: json['product_name']?.toString() ?? '',
  );

  String _productName(Map<String, dynamic> json) {
    final name = json['product_name']?.toString() ?? '';
    final displayName = name.replaceAll(RegExp(r'\s*\d+(\.\d+)?kg'), '').trim();
    final produce = _produce(json);
    final variety = varietyName(json['variety'], produce: produce);

    if (produce.isEmpty) {
      return displayName.isEmpty ? '예약 상품' : displayName;
    }
    return variety.contains(produce) ? variety : '$variety $produce';
  }

  String _dateLabel(Object? value) {
    final raw = value?.toString();
    if (raw == null || raw.isEmpty) {
      return '';
    }

    final date = DateTime.tryParse(raw);
    if (date == null) {
      return raw;
    }
    return '${date.month.toString().padLeft(2, '0')}.${date.day.toString().padLeft(2, '0')}';
  }

  String _imageUrl(Object? value, {required String produce}) {
    final url = value?.toString();
    if (url == null || url.isEmpty) {
      // 사진이 없는 배나 복숭아에 사과 사진을 보여 주지 않는다.
      if (produce != '사과') {
        return '';
      }
      return 'https://images.unsplash.com/photo-1570913149827-d2ac84ab3f9a?auto=format&fit=crop&w=900&q=80';
    }
    return _mediaUrl(url);
  }

  String _mediaUrl(String value) {
    if (value.isEmpty) {
      return value;
    }

    final uri = Uri.tryParse(value);
    if (uri == null || !uri.hasScheme) {
      return value;
    }

    if (uri.host == 'cheng80.myqnapcloud.com') {
      return ApiClient.buildPublicImageProxyUrl(value);
    }

    return value;
  }

  Object? _farmValue(Map<String, dynamic> json, String key) {
    final direct = json[key];
    if (direct != null) {
      return direct;
    }

    final farm = json['farm'];
    if (farm is Map<String, dynamic>) {
      return farm[key];
    }
    return null;
  }

  String _farmString(
    Map<String, dynamic> json,
    String key, {
    String fallback = '',
  }) {
    final value = _farmValue(json, key)?.toString().trim();
    if (value == null || value.isEmpty) {
      return fallback;
    }
    return value;
  }

  int _asInt(Object? value) {
    if (value is int) {
      return value;
    }
    if (value is num) {
      return value.toInt();
    }
    return int.tryParse(value?.toString() ?? '') ?? 0;
  }

  double _asDouble(Object? value) {
    if (value is double) {
      return value;
    }
    if (value is num) {
      return value.toDouble();
    }
    return double.tryParse(value?.toString() ?? '') ?? 0;
  }
}
