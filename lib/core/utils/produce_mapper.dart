/// 서버의 작물 종류와 품종 값을 고객 화면에 쓰는 한글 이름으로 바꾼다.
/// 코드와 한글을 모두 받는다. 이전 QA 데이터에 두 형식이 섞여 있다.
String produceName(Object? fruitType, {String productName = ''}) {
  final raw = fruitType?.toString().trim() ?? '';
  final known = switch (raw.toLowerCase()) {
    'apple' || '사과' => '사과',
    'pear' || '배' => '배',
    'peach' || '복숭아' => '복숭아',
    'cherry_tomato' || '방울토마토' => '방울토마토',
    _ => '',
  };
  if (known.isNotEmpty) {
    return known;
  }
  // 모르는 영문 코드는 고객 화면에 그대로 드러내지 않는다.
  if (RegExp('[가-힣]').hasMatch(raw)) {
    return raw;
  }
  for (final name in const ['방울토마토', '복숭아', '사과']) {
    if (productName.contains(name)) {
      return name;
    }
  }
  return RegExp(r'(^|\s)배(\s|$)').hasMatch(productName) ? '배' : '';
}

/// '신고'는 배 품종이다. 사과로 등록된 이전 데이터에서만 '양광'으로 바꾼다.
String varietyName(Object? value, {required String produce}) {
  final raw = value?.toString().trim() ?? '';
  final isShingo = raw == '신고' || raw.toLowerCase() == 'shingo';
  if (isShingo) {
    return produce == '사과' ? '양광' : '신고';
  }
  return switch (raw.toLowerCase()) {
    'fuji' => '부사',
    'yanggwang' || 'yangkwang' => '양광',
    '' => produce,
    _ => raw,
  };
}
