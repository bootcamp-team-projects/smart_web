import 'package:flutter/material.dart';

typedef GuideItem = ({IconData icon, String title, String description});

/// 작물별 보관과 활용 안내. 모두 일반적인 가정 보관 방법이다.
class ProduceGuide {
  const ProduceGuide({required this.produce, required this.storage, required this.enjoy});

  final String produce;
  final List<GuideItem> storage;
  final List<GuideItem> enjoy;
}

const produceGuides = [
  ProduceGuide(
    produce: '사과',
    storage: [
      (icon: Icons.ac_unit_outlined, title: '수령 후 냉장 보관', description: '도착한 사과는 가능한 빨리 냉장 보관하면 신선도를 더 오래 유지할 수 있습니다.'),
      (icon: Icons.inventory_2_outlined, title: '나누어 보관', description: '지퍼백이나 위생팩에 나누어 담아 보관하면 수분 손실을 줄이는 데 도움이 됩니다.'),
      (icon: Icons.spa_outlined, title: '다른 과일과 분리', description: '다른 과일과 함께 두면 숙성이 빨라질 수 있어 따로 보관하는 것을 권장합니다.'),
      (icon: Icons.warning_amber_outlined, title: '얼지 않게 주의', description: '너무 낮은 온도에서 얼면 식감이 변할 수 있으니 냉동에 가까운 보관은 피해주세요.'),
    ],
    enjoy: [
      (icon: Icons.restaurant_outlined, title: '그대로 씻어 먹기', description: '사과 본연의 식감과 향을 가장 잘 느낄 수 있습니다.'),
      (icon: Icons.eco_outlined, title: '샐러드에 곁들이기', description: '신선한 채소와 함께 먹으면 산뜻한 단맛이 살아납니다.'),
      (icon: Icons.bakery_dining_outlined, title: '디저트로 즐기기', description: '구운 사과, 사과파이, 요거트 토핑으로 활용하기 좋습니다.'),
      (icon: Icons.local_cafe_outlined, title: '주스와 스무디', description: '아침이나 간식으로 가볍게 즐기기 좋은 방법입니다.'),
    ],
  ),
  ProduceGuide(
    produce: '배',
    storage: [
      (icon: Icons.ac_unit_outlined, title: '하나씩 싸서 냉장', description: '키친타월이나 신문지로 하나씩 싸서 냉장 보관하면 마르는 것을 줄일 수 있습니다.'),
      (icon: Icons.spa_outlined, title: '사과와 떨어뜨려 보관', description: '사과와 함께 두면 배가 빨리 무를 수 있습니다.'),
      (icon: Icons.inventory_2_outlined, title: '눌리지 않게', description: '겹쳐 쌓지 않으면 눌려서 생기는 멍을 줄일 수 있습니다.'),
    ],
    enjoy: [
      (icon: Icons.restaurant_outlined, title: '차갑게 깎아 먹기', description: '먹기 전에 차갑게 하면 시원한 과즙을 즐기기 좋습니다.'),
      (icon: Icons.outdoor_grill_outlined, title: '고기 양념에 넣기', description: '갈아서 불고기나 갈비 양념에 넣으면 단맛을 더할 수 있습니다.'),
      (icon: Icons.local_cafe_outlined, title: '따뜻한 배차', description: '얇게 썰어 생강과 함께 끓이면 따뜻하게 마실 수 있습니다.'),
    ],
  ),
  ProduceGuide(
    produce: '복숭아',
    storage: [
      (icon: Icons.thermostat_outlined, title: '단단하면 실온에서', description: '덜 익은 복숭아는 서늘하고 그늘진 곳에 두면 부드러워집니다.'),
      (icon: Icons.ac_unit_outlined, title: '먹기 전에 잠깐 냉장', description: '오래 차갑게 두면 단맛이 덜 느껴질 수 있어 먹기 한두 시간 전에 넣는 것이 좋습니다.'),
      (icon: Icons.warning_amber_outlined, title: '받은 날 상태 확인', description: '쉽게 무르므로 눌린 것부터 먼저 드세요.'),
    ],
    enjoy: [
      (icon: Icons.restaurant_outlined, title: '그대로 먹기', description: '표면의 털을 흐르는 물에 부드럽게 씻어 드세요.'),
      (icon: Icons.icecream_outlined, title: '요거트에 곁들이기', description: '작게 썰어 요거트나 아이스크림에 올리기 좋습니다.'),
      (icon: Icons.kitchen_outlined, title: '조림으로 오래 즐기기', description: '무르기 시작한 복숭아는 설탕에 조려 냉장 보관할 수 있습니다.'),
    ],
  ),
  ProduceGuide(
    produce: '방울토마토',
    storage: [
      (icon: Icons.thermostat_outlined, title: '며칠 안에 먹으면 실온', description: '직사광선이 없는 서늘한 곳에 두면 맛과 향을 살리기 좋습니다.'),
      (icon: Icons.ac_unit_outlined, title: '많이 익었으면 냉장', description: '더 무르기 전에 냉장 보관하고, 먹기 전에 잠시 꺼내 두세요.'),
      (icon: Icons.water_drop_outlined, title: '씻지 말고 보관', description: '물기가 남으면 상하기 쉬우니 먹기 직전에 씻어 주세요.'),
    ],
    enjoy: [
      (icon: Icons.restaurant_outlined, title: '씻어서 바로 먹기', description: '어린아이에게는 목에 걸리지 않게 길게 네 조각으로 잘라 주세요.'),
      (icon: Icons.eco_outlined, title: '샐러드와 도시락', description: '따로 손질할 것이 적어 샐러드나 도시락에 넣기 좋습니다.'),
      (icon: Icons.outdoor_grill_outlined, title: '올리브유에 굽기', description: '살짝 구우면 단맛이 진해져 파스타나 빵에 곁들이기 좋습니다.'),
    ],
  ),
];

class ProduceGuideChips extends StatelessWidget {
  const ProduceGuideChips({super.key, required this.selected, required this.onSelected});

  final ProduceGuide selected;
  final ValueChanged<ProduceGuide> onSelected;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final guide in produceGuides)
          ChoiceChip(
            label: Text(guide.produce),
            selected: guide == selected,
            onSelected: (_) => onSelected(guide),
          ),
      ],
    );
  }
}
