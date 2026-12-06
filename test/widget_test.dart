import 'package:flutter_test/flutter_test.dart';

import 'package:xiaorizi/main.dart';

void main() {
  testWidgets('首页能打开并显示 App 名称', (tester) async {
    await tester.pumpWidget(const XiaoriziApp());
    expect(find.text('小日子'), findsOneWidget);
  });
}
