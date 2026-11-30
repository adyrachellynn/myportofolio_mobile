import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:myportofolio_mobile/main.dart';
import 'package:myportofolio_mobile/screens/education_list_screen.dart';
import 'package:myportofolio_mobile/screens/login_screen.dart';
import 'package:myportofolio_mobile/services/api_client.dart';
import 'package:myportofolio_mobile/services/auth_state.dart';
import 'package:myportofolio_mobile/widgets/project_card.dart';
import 'package:provider/provider.dart';

ApiClient api() => ApiClient(
  client: MockClient((request) async {
    expect(request.url.path, '/api/v1/education/');
    expect(request.headers.containsKey('Authorization'), isFalse);
    return http.Response('[]', 200);
  }),
);

void main() {
  for (final size in [
    const Size(320, 480),
    const Size(360, 300),
    const Size(1536, 864),
  ]) {
    testWidgets(
      'Five Home cards fit and Education is publicly reachable: $size',
      (tester) async {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        await tester.pumpWidget(MyApp(apiClient: api()));
        expect(find.byType(ItemCard), findsNWidgets(5));
        final label = find.text('Lihat Education');
        await tester.ensureVisible(label);
        await tester.pumpAndSettle();
        expect(label.hitTestable(), findsOneWidget);
        expect(tester.takeException(), isNull);
        await tester.tap(label);
        await tester.pumpAndSettle();
        expect(find.byType(EducationListScreen), findsOneWidget);
        expect(find.byType(LoginScreen), findsNothing);
        expect(
          tester
              .element(find.byType(EducationListScreen))
              .read<AuthState>()
              .isLoggedIn,
          isFalse,
        );
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets('Drawer links public Education and retains Home navigation', (
    tester,
  ) async {
    tester.platformDispatcher.textScaleFactorTestValue = 0.8;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpWidget(MyApp(apiClient: api()));
    await tester.tap(find.byTooltip('Open navigation menu'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Lihat Education').hitTestable());
    await tester.pumpAndSettle();
    expect(find.byType(EducationListScreen), findsOneWidget);
    expect(find.byType(LoginScreen), findsNothing);
    await tester.tap(find.byTooltip('Open navigation menu'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Home'));
    await tester.pumpAndSettle();
    expect(find.byType(ItemCard), findsNWidgets(5));
    expect(tester.takeException(), isNull);
  });
}
