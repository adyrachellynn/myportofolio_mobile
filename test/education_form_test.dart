import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:myportofolio_mobile/screens/education_list_screen.dart';
import 'package:myportofolio_mobile/screens/login_screen.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:myportofolio_mobile/services/auth_state.dart';
import 'package:myportofolio_mobile/services/api_client.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:myportofolio_mobile/main.dart';
import 'package:myportofolio_mobile/screens/education_form.dart';
import 'package:myportofolio_mobile/screens/menu.dart';

Finder field(String label) => find.ancestor(
  of: find.byWidgetPredicate(
    (widget) =>
        widget is InputDecorator && widget.decoration.labelText == label,
  ),
  matching: find.byType(TextFormField),
);

Future<void> enter(WidgetTester tester, String label, String value) async {
  final target = field(label);
  await tester.ensureVisible(target);
  await tester.enterText(target, value);
  tester.testTextInput.hide();
  await tester.pumpAndSettle();
}

Future<void> save(WidgetTester tester) async {
  await tester.ensureVisible(find.text('Simpan'));
  await tester.tap(find.text('Simpan'));
  await tester.pumpAndSettle();
}

Widget educationApp() => MultiProvider(
  providers: [
    Provider<ApiClient>(
      create: (_) => ApiClient(
        client: MockClient((request) async {
          if (request.method == 'GET') {
            return http.Response(
              jsonEncode([
                {
                  'id': 'saved',
                  'title': 'S1 Sistem Informasi',
                  'institution': 'Universitas Indonesia',
                  'year': '2025 - Sekarang',
                },
              ]),
              200,
            );
          }
          final body = jsonDecode(request.body) as Map<String, dynamic>;
          expect(body['category'], 'cert');
          expect(request.headers['Authorization'], 'Token test-only');
          return http.Response(
            jsonEncode({
              ...body,
              'id': 'saved',
              'category_display': 'Certification',
            }),
            201,
          );
        }),
      ),
      dispose: (_, api) => api.close(),
    ),
    ChangeNotifierProvider(
      create: (context) =>
          AuthState(context.read<ApiClient>(), initialToken: 'test-only'),
    ),
  ],
  child: const MaterialApp(home: EducationFormPage()),
);

void main() {
  testWidgets('Required fields, limits, and optional HTTP(S) URL validation', (
    tester,
  ) async {
    await tester.pumpWidget(educationApp());
    for (final entry in {
      'Nama Gelar / Sertifikasi': 255,
      'Institusi / Penyelenggara': 255,
      'Tahun / Periode': 50,
    }.entries) {
      final input = tester.widget<TextFormField>(field(entry.key));
      expect(input.validator!(null), isNotNull);
      expect(input.validator!('   '), isNotNull);
      expect(input.validator!('x' * entry.value), isNull);
      expect(input.validator!('x' * (entry.value + 1)), isNotNull);
    }
    final url = tester.widget<TextFormField>(
      field('URL Gambar / Logo Institusi'),
    );
    for (final invalid in [
      'abc',
      'ftp://example.com',
      'https://',
      'https://bad host/logo',
      'https://-invalid.com/logo',
      'https://example.com:99999/logo',
    ]) {
      expect(url.validator!(invalid), isNotNull);
    }
    for (final valid in [
      '',
      '  ',
      'https://example.com/logo.png',
      'http://example.com',
    ]) {
      expect(url.validator!(valid), isNull);
    }
    await save(tester);
    expect(find.byType(AlertDialog), findsNothing);
    expect(
      find.text('Nama gelar / sertifikasi tidak boleh kosong!'),
      findsOneWidget,
    );
  });

  testWidgets('Narrow form submits all values and opens refreshed list', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(educationApp());
    await enter(tester, 'Nama Gelar / Sertifikasi', 'S1 Sistem Informasi');
    await enter(tester, 'Institusi / Penyelenggara', 'Universitas Indonesia');
    await enter(tester, 'Tahun / Periode', '2025 - Sekarang');
    await tester.ensureVisible(find.byType(DropdownButtonFormField<String>));
    await tester.tap(find.byType(DropdownButtonFormField<String>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Certification').last);
    await tester.pumpAndSettle();
    await enter(tester, 'Deskripsi', 'Fokus studi teknologi');
    await enter(tester, 'URL Gambar / Logo Institusi', 'invalid');
    await save(tester);
    expect(find.byType(AlertDialog), findsNothing);
    expect(
      find.text('Masukkan URL http atau https yang valid!'),
      findsOneWidget,
    );
    await enter(
      tester,
      'URL Gambar / Logo Institusi',
      'https://example.com/logo.png',
    );
    await save(tester);
    expect(find.text('Education berhasil ditambahkan!'), findsOneWidget);
    for (final text in [
      'Nama Gelar / Sertifikasi: S1 Sistem Informasi',
      'Institusi / Penyelenggara: Universitas Indonesia',
      'Tahun / Periode: 2025 - Sekarang',
      'Kategori: Certification',
      'Deskripsi: Fokus studi teknologi',
      'URL Gambar / Logo Institusi: https://example.com/logo.png',
    ]) {
      expect(find.text(text), findsOneWidget);
    }
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsNothing);
    expect(find.byType(EducationFormPage), findsNothing);
    expect(find.byType(EducationListScreen), findsOneWidget);
    expect(find.text('S1 Sistem Informasi'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Education card pushes; drawer replaces and Home returns', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(900, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    tester.platformDispatcher.textScaleFactorTestValue = 0.8;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpWidget(
      MyApp(
        apiClient: ApiClient(
          client: MockClient(
            (_) async => http.Response('{"token":"test-only"}', 200),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Tambah Education'));
    await tester.pumpAndSettle();
    expect(find.byType(LoginScreen), findsOneWidget);
    await enter(tester, 'Username', 'test-user');
    await enter(tester, 'Password', 'test-password');
    await tester.tap(find.widgetWithText(ElevatedButton, 'Login'));
    await tester.pumpAndSettle();
    expect(find.byType(EducationFormPage), findsOneWidget);
    expect(
      find.text('Kamu telah menekan tombol Tambah Education!'),
      findsOneWidget,
    );
    final context = tester.element(find.byType(EducationFormPage));
    expect(Navigator.of(context).canPop(), isTrue);
    Navigator.of(context).pop();
    await tester.pumpAndSettle();
    expect(find.byType(MyHomePage), findsOneWidget);
    await tester.tap(find.byTooltip('Open navigation menu'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add Education'));
    await tester.pumpAndSettle();
    expect(find.byType(EducationFormPage), findsOneWidget);
    expect(
      Navigator.of(tester.element(find.byType(EducationFormPage))).canPop(),
      isFalse,
    );
    await tester.tap(find.byTooltip('Open navigation menu'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Home'));
    await tester.pumpAndSettle();
    expect(find.byType(MyHomePage), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
