import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:myportofolio_mobile/models/education.dart';
import 'package:myportofolio_mobile/screens/education_detail_screen.dart';
import 'package:myportofolio_mobile/screens/education_list_screen.dart';
import 'package:myportofolio_mobile/services/api_client.dart';
import 'package:myportofolio_mobile/services/auth_state.dart';
import 'package:provider/provider.dart';

Widget app(ApiClient api) => MultiProvider(
  providers: [
    Provider<ApiClient>.value(value: api),
    ChangeNotifierProvider(create: (_) => AuthState(api)),
  ],
  child: const MaterialApp(home: EducationListScreen()),
);

void main() {
  testWidgets('Public list loads once and empty state supports refresh', (
    tester,
  ) async {
    final pending = Completer<http.Response>();
    var calls = 0;
    final api = ApiClient(
      client: MockClient((request) {
        expect(request.headers.containsKey('Authorization'), isFalse);
        calls++;
        return calls == 1
            ? pending.future
            : Future.value(http.Response('[]', 200));
      }),
    );
    addTearDown(api.close);
    await tester.pumpWidget(app(api));
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    pending.complete(http.Response('[]', 200));
    await tester.pumpAndSettle();
    expect(find.text('Belum ada Education.'), findsOneWidget);
    tester.element(find.byType(EducationListScreen)).markNeedsBuild();
    await tester.pump();
    expect(calls, 1);
    await tester.drag(find.byType(SingleChildScrollView), const Offset(0, 400));
    await tester.pumpAndSettle();
    expect(calls, 2);
  });

  testWidgets('Retry fetches list and tapping opens complete selected entry', (
    tester,
  ) async {
    var calls = 0;
    final api = ApiClient(
      client: MockClient((_) async {
        if (++calls == 1) return http.Response('PRIVATE RESPONSE', 500);
        return http.Response(
          jsonEncode([
            {
              'id': 'selected',
              'title': 'Certificate',
              'institution': 'Example Institute',
              'year': '2026',
              'category': 'cert',
              'category_display': 'Certification',
              'description': 'Course description',
              'image_url': null,
              'star_count': 2,
              'is_starred': false,
              'starred_by_names': 'Example User',
            },
          ]),
          200,
        );
      }),
    );
    addTearDown(api.close);
    await tester.pumpWidget(app(api));
    await tester.pumpAndSettle();
    expect(find.textContaining('PRIVATE'), findsNothing);
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Certificate'));
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<EducationDetailScreen>(find.byType(EducationDetailScreen))
          .education
          .id,
      'selected',
    );
    for (final text in [
      'ID: selected',
      'Nama Gelar / Sertifikasi: Certificate',
      'Institusi / Penyelenggara: Example Institute',
      'Tahun / Periode: 2026',
      'Kode Kategori: cert',
      'Kategori: Certification',
      'Deskripsi: Course description',
      'URL Gambar / Logo Institusi: Tidak tersedia',
      'Jumlah Bintang: 2',
      'Dibintangi oleh Anda: Tidak',
      'Dibintangi oleh: Example User',
    ]) {
      expect(find.text(text), findsOneWidget);
    }
    expect(find.byType(Image), findsNothing);
  });

  testWidgets('Refresh failure shows Retry without an unhandled exception', (
    tester,
  ) async {
    var calls = 0;
    final api = ApiClient(
      client: MockClient(
        (_) async => ++calls == 1
            ? http.Response('[]', 200)
            : http.Response('PRIVATE', 503),
      ),
    );
    addTearDown(api.close);
    await tester.pumpWidget(app(api));
    await tester.pumpAndSettle();
    await tester.drag(find.byType(SingleChildScrollView), const Offset(0, 400));
    await tester.pumpAndSettle();
    expect(find.text('Retry'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Optional values have readable fallbacks and detail scrolls', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 480);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      const MaterialApp(
        home: EducationDetailScreen(
          education: Education(
            title: 'Degree',
            institution: 'Institute',
            year: '2026',
          ),
        ),
      ),
    );
    expect(find.text('Deskripsi: Tidak tersedia'), findsOneWidget);
    expect(
      find.text('URL Gambar / Logo Institusi: Tidak tersedia'),
      findsOneWidget,
    );
    await tester.ensureVisible(find.text('Dibintangi oleh: Tidak tersedia'));
    await tester.pumpAndSettle();
    expect(
      find.text('Dibintangi oleh: Tidak tersedia').hitTestable(),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });
}
