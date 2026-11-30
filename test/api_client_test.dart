import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:myportofolio_mobile/models/interest.dart';
import 'package:myportofolio_mobile/services/api_client.dart';

void main() {
  group('ApiClient Interests & Auth', () {
    test('getInterests parses snake_case JSON and nullable image', () async {
      final mockClient = MockClient((request) async {
        expect(request.method, 'GET');
        expect(request.url.path, '/api/v1/interests/');
        return http.Response(
          jsonEncode([
            {
              'id': '11111111-1111-1111-1111-111111111111',
              'title': 'Backend Development',
              'skill': 'Django, PostgreSQL',
              'image': null,
              'star_count': 3,
              'is_starred': true,
            },
          ]),
          200,
        );
      });

      final apiClient = ApiClient(
        client: mockClient,
        baseUrl: 'http://localhost:8000',
      );
      final interests = await apiClient.getInterests();

      expect(interests, hasLength(1));
      expect(interests.first.id, '11111111-1111-1111-1111-111111111111');
      expect(interests.first.title, 'Backend Development');
      expect(interests.first.skill, 'Django, PostgreSQL');
      expect(interests.first.image, '');
      expect(interests.first.starCount, 3);
      expect(interests.first.isStarred, isTrue);
    });

    test(
      'createInterest sends token header and excludes read-only fields',
      () async {
        final mockClient = MockClient((request) async {
          expect(request.method, 'POST');
          expect(request.url.path, '/api/v1/interests/');
          expect(request.headers['Authorization'], 'Token secret-token');

          final body = jsonDecode(request.body) as Map<String, dynamic>;
          expect(body.containsKey('id'), isFalse);
          expect(body.containsKey('star_count'), isFalse);
          expect(body.containsKey('is_starred'), isFalse);
          expect(body['title'], 'Mobile Development');
          expect(body['skill'], 'Flutter, Dart');

          return http.Response(
            jsonEncode({
              'id': '22222222-2222-2222-2222-222222222222',
              'title': 'Mobile Development',
              'skill': 'Flutter, Dart',
              'image': '',
              'star_count': 0,
              'is_starred': false,
            }),
            201,
          );
        });

        final apiClient = ApiClient(
          client: mockClient,
          baseUrl: 'http://localhost:8000',
        );
        final created = await apiClient.createInterest(
          const Interest(
            id: 'should-not-be-sent',
            title: 'Mobile Development',
            skill: 'Flutter, Dart',
          ),
          token: 'secret-token',
        );

        expect(created.id, '22222222-2222-2222-2222-222222222222');
        expect(created.title, 'Mobile Development');
      },
    );

    test('updateInterest sends PATCH with token header', () async {
      final mockClient = MockClient((request) async {
        expect(request.method, 'PATCH');
        expect(
          request.url.path,
          '/api/v1/interests/22222222-2222-2222-2222-222222222222/',
        );
        expect(request.headers['Authorization'], 'Token secret-token');

        return http.Response(
          jsonEncode({
            'id': '22222222-2222-2222-2222-222222222222',
            'title': 'Updated Interest',
            'skill': 'Flutter',
            'image': 'https://example.com/icon.png',
            'star_count': 1,
            'is_starred': false,
          }),
          200,
        );
      });

      final apiClient = ApiClient(
        client: mockClient,
        baseUrl: 'http://localhost:8000',
      );
      final updated = await apiClient.updateInterest(
        '22222222-2222-2222-2222-222222222222',
        const Interest(
          title: 'Updated Interest',
          skill: 'Flutter',
          image: 'https://example.com/icon.png',
        ),
        token: 'secret-token',
      );

      expect(updated.title, 'Updated Interest');
      expect(updated.image, 'https://example.com/icon.png');
    });

    test('deleteInterest sends DELETE and succeeds on 204', () async {
      final mockClient = MockClient((request) async {
        expect(request.method, 'DELETE');
        expect(
          request.url.path,
          '/api/v1/interests/22222222-2222-2222-2222-222222222222/',
        );
        expect(request.headers['Authorization'], 'Token secret-token');
        return http.Response('', 204);
      });

      final apiClient = ApiClient(
        client: mockClient,
        baseUrl: 'http://localhost:8000',
      );
      await apiClient.deleteInterest(
        '22222222-2222-2222-2222-222222222222',
        token: 'secret-token',
      );
    });

    test('throws ApiException on 401 unauthorized', () async {
      final mockClient = MockClient((request) async {
        return http.Response('{"detail":"Invalid token."}', 401);
      });

      final apiClient = ApiClient(
        client: mockClient,
        baseUrl: 'http://localhost:8000',
      );

      await expectLater(
        () => apiClient.createInterest(
          const Interest(title: 'AI', skill: 'Python'),
          token: 'expired-token',
        ),
        throwsA(
          isA<ApiException>().having((e) => e.statusCode, 'statusCode', 401),
        ),
      );
    });

    test('obtainToken returns token string on 200', () async {
      final mockClient = MockClient((request) async {
        expect(request.method, 'POST');
        expect(request.url.path, '/api/v1/auth/token/');
        return http.Response(jsonEncode({'token': 'abc123token'}), 200);
      });

      final apiClient = ApiClient(
        client: mockClient,
        baseUrl: 'http://localhost:8000',
      );
      final token = await apiClient.obtainToken('admin', 'secret');
      expect(token, 'abc123token');
    });
  });
}
