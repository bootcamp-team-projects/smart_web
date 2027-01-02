import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_web/core/session/mock_auth_session.dart';
import 'package:smart_web/data/models/product_model.dart';
import 'package:smart_web/presentation/views/home/produce_guide.dart';
import 'package:smart_web/presentation/widgets/produce_image.dart';
import 'package:smart_web/presentation/widgets/product_card.dart';

ProductModel _product(String produce) => ProductModel(
  productId: 1,
  name: '시험 $produce',
  farmName: '농가',
  produce: produce,
  variety: produce,
  packageUnitKg: 2,
  price: 1000,
  harvestStartLabel: '05.01',
  harvestEndLabel: '05.02',
  availableKg: 30,
  imageUrl: '',
  openSlotCount: 1,
);

void main() {
  for (final produce in ['사과', '배', '복숭아', '방울토마토', '']) {
    testWidgets('사진이 없으면 그림을 보여 준다: $produce', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SizedBox(width: 360, child: ProductCard(product: _product(produce))),
          ),
        ),
      );
      expect(find.byType(ProduceIllustration), findsOneWidget);
      expect(find.text('사진 준비 중'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  test('추가한 모든 작물에 보관과 활용 안내가 있다', () {
    expect(produceGuides.map((guide) => guide.produce), ['사과', '배', '복숭아', '방울토마토']);
    expect(produceGuides.every((guide) => guide.storage.length >= 3 && guide.enjoy.length >= 3), isTrue);
  });

  testWidgets('안내할 작물을 고를 수 있다', (tester) async {
    ProduceGuide? picked;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ProduceGuideChips(selected: produceGuides.first, onSelected: (guide) => picked = guide),
        ),
      ),
    );
    await tester.tap(find.text('복숭아'));
    expect(picked?.produce, '복숭아');
  });

  test('로그인 정보는 저장했다가 되살리고 로그아웃하면 지운다', () async {
    MockAuthSession.login(token: 'test-token', userRole: 'CUSTOMER');
    MockAuthSession.accessToken = null;
    await MockAuthSession.restore();
    expect(MockAuthSession.accessToken, 'test-token');
    MockAuthSession.logout();
    await MockAuthSession.restore();
    expect(MockAuthSession.isLoggedIn, isFalse);
  });
}
