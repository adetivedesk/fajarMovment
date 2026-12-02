import 'package:fajarmov/main.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('home shows the brand and the installed version', (tester) async {
    await tester.pumpWidget(FajarMovApp(versionLoader: () async => 'fajarMov 0.1.7 (build 7)'));
    await tester.pumpAndSettle();

    expect(find.text('THE FAJR'), findsOneWidget);
    expect(find.text('MOVEMENT'), findsOneWidget);
    expect(find.text('RISE • PRAY • LEAD • SERVE'), findsOneWidget);
    expect(find.text('fajarMov 0.1.7 (build 7)'), findsOneWidget);
  });
}
