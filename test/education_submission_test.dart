import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:myportofolio_mobile/main.dart';
import 'package:myportofolio_mobile/screens/education_form.dart';
import 'package:myportofolio_mobile/screens/education_list_screen.dart';
import 'package:myportofolio_mobile/screens/login_screen.dart';
import 'package:myportofolio_mobile/services/api_client.dart';
import 'package:myportofolio_mobile/services/auth_state.dart';
import 'package:provider/provider.dart';

Finder field(String label) => find.ancestor(
  of: find.byWidgetPredicate(
    (widget) =>
        widget is InputDecorator && widget.decoration.labelText == label,
  ),
  matching: find.byType(TextFormField),
);

Future<void> fill(WidgetTester tester, String label, String value) async {
  await tester.ensureVisible(field(label));
  await tester.enterText(field(label), value);
  tester.testTextInput.hide();
  await tester.pumpAndSettle();
}

Future<void> fillRequired(WidgetTester tester) async {
  await fill(tester, 'Nama Gelar / Sertifikasi', 'Degree');
  await fill(tester, 'Institusi / Penyelenggara', 'Institute');
  await fill(tester, 'Tahun / Periode', '2026');
}

Widget formApp(ApiClient api, AuthState auth) => MultiProvider(
  providers: [
    Provider<ApiClient>.value(value: api),
    ChangeNotifierProvider<AuthState>.value(value: auth),
  ],
  child: const MaterialApp(home: EducationFormPage()),
);

String valueOf(WidgetTester tester, String label) => tester
    .widget<EditableText>(
      find.descendant(of: field(label), matching: find.byType(EditableText)),
    )
    .controller
    .text;

void main() {
  for (final viaDrawer in [false, true]) {
    testWidgets(
      'Education guard cancels and resumes after login (drawer: $viaDrawer)',
      (tester) async {
        tester.platformDispatcher.textScaleFactorTestValue = 0.8;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        final api = ApiClient(
          client: MockClient(
            (_) async => http.Response('{"token":"test-only"}', 200),
          ),
        );
        await tester.pumpWidget(MyApp(apiClient: api));
        Future<void> open() async {
          if (viaDrawer) {
            await tester.tap(find.byTooltip('Open navigation menu'));
            await tester.pumpAndSettle();
          }
          final label = find.text(
            viaDrawer ? 'Add Education' : 'Tambah Education',
          );
          await tester.ensureVisible(label);
          await tester.tap(label);
          await tester.pumpAndSettle();
        }

        await open();
        expect(find.byType(LoginScreen), findsOneWidget);
        await tester.pageBack();
        await tester.pumpAndSettle();
        expect(find.byType(EducationFormPage), findsNothing);
        if (viaDrawer) {
          await tester.tap(find.text('Add Education'));
          await tester.pumpAndSettle();
        } else {
          await open();
        }
        await fill(tester, 'Username', 'test-user');
        await fill(tester, 'Password', 'test-password');
        await tester.tap(find.widgetWithText(ElevatedButton, 'Login'));
        await tester.pumpAndSettle();
        expect(find.byType(EducationFormPage), findsOneWidget);
      },
    );
  }

  testWidgets('One POST while busy; success confirms then fetches fresh list', (
    tester,
  ) async {
    var posts = 0;
    var gets = 0;
    http.Request? posted;
    final pending = Completer<http.Response>();
    final api = ApiClient(
      client: MockClient((request) async {
        if (request.method == 'GET') {
          gets++;
          return http.Response(
            '[{"id":"saved","title":"Degree","institution":"Institute","year":"2026"}]',
            200,
          );
        }
        posts++;
        posted = request;
        return pending.future;
      }),
    );
    final auth = AuthState(api, initialToken: 'test-only');
    addTearDown(api.close);
    addTearDown(auth.dispose);
    await tester.pumpWidget(formApp(api, auth));
    await fillRequired(tester);
    await tester.ensureVisible(find.text('Simpan'));
    final callback = tester
        .widget<ElevatedButton>(find.byType(ElevatedButton))
        .onPressed!;
    callback();
    callback();
    await tester.pump();
    expect(posts, 1);
    expect(posted!.headers['Authorization'], 'Token test-only');
    expect(jsonDecode(posted!.body), {
      'title': 'Degree',
      'institution': 'Institute',
      'year': '2026',
      'category': 'formal',
      'description': '',
      'image_url': null,
    });
    expect(
      tester.widget<ElevatedButton>(find.byType(ElevatedButton)).onPressed,
      isNull,
    );
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(find.byType(AlertDialog), findsNothing);
    pending.complete(
      http.Response(
        '{"id":"saved","title":"Degree","institution":"Institute","year":"2026"}',
        201,
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Education berhasil ditambahkan!'), findsOneWidget);
    expect(gets, 0);
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    expect(find.byType(EducationListScreen), findsOneWidget);
    expect(find.text('Degree'), findsOneWidget);
    expect(gets, 1);
    expect(tester.takeException(), isNull);
  });

  for (final status in [200, 401, 403, 500]) {
    testWidgets('HTTP $status preserves input and handles error safely', (
      tester,
    ) async {
      var posts = 0;
      final api = ApiClient(
        client: MockClient((request) async {
          if (request.url.path.endsWith('/token/')) {
            return http.Response('{"token":"renewed-test"}', 200);
          }
          posts++;
          return http.Response(
            status == 200
                ? '{"title":"Degree","institution":"Institute","year":"2026"}'
                : 'PRIVATE',
            status,
          );
        }),
      );
      final auth = AuthState(api, initialToken: 'test-only');
      addTearDown(api.close);
      addTearDown(auth.dispose);
      await tester.pumpWidget(formApp(api, auth));
      await fillRequired(tester);
      await fill(tester, 'Deskripsi', 'Keep this description');
      await tester.ensureVisible(find.text('Simpan'));
      await tester.tap(find.text('Simpan'));
      await tester.pumpAndSettle();
      expect(posts, 1);
      expect(find.byType(AlertDialog), findsNothing);
      expect(find.textContaining('PRIVATE'), findsNothing);
      if (status == 401) {
        expect(auth.isLoggedIn, isFalse);
        expect(find.byType(LoginScreen), findsOneWidget);
        await fill(tester, 'Username', 'test-user');
        await fill(tester, 'Password', 'test-password');
        await tester.tap(find.widgetWithText(ElevatedButton, 'Login'));
        await tester.pumpAndSettle();
        expect(auth.isLoggedIn, isTrue);
        expect(posts, 1);
      } else if (status == 403) {
        expect(find.textContaining('tidak punya izin'), findsOneWidget);
      } else {
        expect(find.textContaining('belum tersimpan'), findsOneWidget);
      }
      expect(valueOf(tester, 'Nama Gelar / Sertifikasi'), 'Degree');
      expect(valueOf(tester, 'Deskripsi'), 'Keep this description');
      expect(
        tester.widget<ElevatedButton>(find.byType(ElevatedButton)).onPressed,
        isNotNull,
      );
      expect(tester.takeException(), isNull);
    });
  }
}
