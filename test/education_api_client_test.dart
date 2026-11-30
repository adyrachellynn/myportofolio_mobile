import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:myportofolio_mobile/models/education.dart';
import 'package:myportofolio_mobile/services/api_client.dart';

void main() {
  const education = Education(
    id: 'server-uuid',
    title: 'Pendidikan',
    institution: 'Universitas',
    year: '2026',
    categoryDisplay: 'Formal Education',
    starCount: 5,
    isStarred: true,
    starredByNames: 'Example User',
  );
  final data = {...education.toJson(), 'id': education.id};

  test('GET uses actual DRF URL without token and reads JSON array', () async {
    final api = ApiClient(
      baseUrl: 'http://example.test/',
      client: MockClient((request) async {
        expect(request.method, 'GET');
        expect(request.url.toString(), 'http://example.test/api/v1/education/');
        expect(request.headers['Accept'], 'application/json');
        expect(request.headers.containsKey('Authorization'), isFalse);
        return http.Response(
          jsonEncode([data]),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      }),
    );
    addTearDown(api.close);
    final items = await api.getEducations();
    expect(items.single.id, 'server-uuid');
    expect(items.single.title, 'Pendidikan');
    expect(items.single.imageUrl, isNull);
  });

  test(
    'POST authenticates with token and omits every read-only field',
    () async {
      final api = ApiClient(
        client: MockClient((request) async {
          expect(request.method, 'POST');
          expect(request.url.path, '/api/v1/education/');
          expect(request.headers['Authorization'], 'Token test-only');
          expect(
            request.headers['Content-Type'],
            'application/json; charset=UTF-8',
          );
          expect(jsonDecode(request.body), {
            'title': 'Pendidikan',
            'institution': 'Universitas',
            'year': '2026',
            'category': 'formal',
            'description': '',
            'image_url': null,
          });
          return http.Response(jsonEncode(data), 201);
        }),
      );
      addTearDown(api.close);
      final saved = await api.createEducation(education, token: 'test-only');
      expect(saved.id, 'server-uuid');
    },
  );

  test('Empty list is accepted', () async {
    final api = ApiClient(
      client: MockClient((_) async => http.Response('[]', 200)),
    );
    addTearDown(api.close);
    expect(await api.getEducations(), isEmpty);
  });

  for (final status in [400, 401, 403, 500]) {
    test(
      'Education GET and POST throw sanitized ApiException for $status',
      () async {
        final api = ApiClient(
          client: MockClient(
            (_) async => http.Response('PRIVATE SERVER RESPONSE', status),
          ),
        );
        addTearDown(api.close);
        final error = isA<ApiException>()
            .having((value) => value.statusCode, 'status code', status)
            .having(
              (value) => value.toString(),
              'safe message',
              isNot(contains('PRIVATE')),
            );
        await expectLater(api.getEducations(), throwsA(error));
        await expectLater(
          api.createEducation(education, token: 'test-only'),
          throwsA(error),
        );
      },
    );
  }
}
