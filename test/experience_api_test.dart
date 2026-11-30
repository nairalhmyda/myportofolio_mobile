import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:myportofolio_mobile/models/experience.dart';
import 'package:myportofolio_mobile/services/api_client.dart';

const _listPath = '/api/v1/experiences/';
const _experienceId = 'a048b3f4-07c1-4c6a-8ac0-5c29543b2b22';
const _detailPath = '$_listPath$_experienceId/';
const _token = 'test-token';

const _fullExperience = <String, Object?>{
  'id': _experienceId,
  'title': 'Riset Kōdō',
  'description': 'Menguji aksesibilitas aplikasi.',
  'category': 'part-time',
  'category_display': 'Part-Time',
  'thumbnail': 'https://portfolio.example/riset.jpg',
  'started_at': '2026-10-11T10:00:00+07:00',
  'ended_at': '2026-11-29T03:30:00Z',
  'is_ongoing': false,
  'star_count': 2,
  'is_starred': false,
  'starred_by_names': ['dina', 'indra'],
};

ApiClient _api(Future<http.Response> Function(http.Request) handle) {
  final client = MockClient(handle);
  addTearDown(client.close);
  return ApiClient(client: client, baseUrl: 'https://portfolio.example');
}

http.Response _jsonResponse(Object value, int status) => http.Response(
  jsonEncode(value),
  status,
  headers: const {'content-type': 'application/json; charset=utf-8'},
);

void _expectPublicGet(http.Request request, String path) {
  expect(request.method, 'GET');
  expect(request.url, Uri.https('portfolio.example', path));
  expect(request.headers['Accept'], 'application/json');
  expect(request.headers['Authorization'], isNull);
}

void _expectAuthenticatedWrite(
  http.Request request,
  String method,
  String path,
) {
  expect(request.method, method);
  expect(request.url, Uri.https('portfolio.example', path));
  expect(request.headers['Content-Type'], startsWith('application/json'));
  expect(request.headers['Authorization'], 'Token $_token');
}

void main() {
  test('GET daftar pengalaman publik membaca seluruh field DRF', () async {
    final api = _api((request) async {
      _expectPublicGet(request, _listPath);
      return _jsonResponse([_fullExperience], 200);
    });

    final result = (await api.getExperiences()).single;

    expect(result.id, _experienceId);
    expect(result.title, 'Riset Kōdō');
    expect(result.description, 'Menguji aksesibilitas aplikasi.');
    expect(result.category, ExperienceCategory.partTime);
    expect(result.categoryDisplay, 'Part-Time');
    expect(result.thumbnail, 'https://portfolio.example/riset.jpg');
    expect(result.startedAt, DateTime.utc(2026, 10, 11, 3));
    expect(result.endedAt, DateTime.utc(2026, 11, 29, 3, 30));
    expect(result.isOngoing, isFalse);
    expect(result.starCount, 2);
    expect(result.isStarred, isFalse);
    expect(result.starredByNames, ['dina', 'indra']);
  });

  test(
    'GET detail publik menerima field opsional yang null atau absen',
    () async {
      final api = _api((request) async {
        _expectPublicGet(request, _detailPath);
        return _jsonResponse({
          'id': _experienceId,
          'title': 'Magang',
          'description': 'Memelihara aplikasi internal.',
          'category': 'internship',
          'thumbnail': null,
          'ended_at': null,
        }, 200);
      });

      final result = await api.getExperience(_experienceId);

      expect(result.id, _experienceId);
      expect(result.category, ExperienceCategory.internship);
      expect(result.categoryDisplay, isEmpty);
      expect(result.thumbnail, isNull);
      expect(result.startedAt, isNull);
      expect(result.endedAt, isNull);
      expect(result.isOngoing, isTrue);
      expect(result.starCount, isZero);
      expect(result.isStarred, isFalse);
      expect(result.starredByNames, isEmpty);
    },
  );

  test('POST mengirim token dan hanya field tulis dalam format DRF', () async {
    final endDate = DateTime(2026, 11, 29, 10, 30);
    final draft = Experience(
      id: _experienceId,
      title: 'Riset Kōdō',
      description: 'Menguji aksesibilitas aplikasi.',
      category: ExperienceCategory.partTime,
      categoryDisplay: 'Part-Time',
      thumbnail: 'https://portfolio.example/riset.jpg',
      startedAt: DateTime.utc(2026, 10, 11, 3),
      endedAt: endDate,
      isOngoing: false,
      starCount: 3,
      isStarred: true,
      starredByNames: const ['dina', 'indra', 'rio'],
    );
    final api = _api((request) async {
      _expectAuthenticatedWrite(request, 'POST', _listPath);
      expect(jsonDecode(request.body), {
        'title': 'Riset Kōdō',
        'description': 'Menguji aksesibilitas aplikasi.',
        'category': 'part-time',
        'thumbnail': 'https://portfolio.example/riset.jpg',
        'ended_at': endDate.toUtc().toIso8601String(),
      });
      return _jsonResponse(_fullExperience, 201);
    });

    final result = await api.createExperience(draft, token: _token);

    expect(result.id, _experienceId);
    expect(result.title, draft.title);
  });

  test('PATCH bisa mengosongkan thumbnail dan tanggal selesai', () async {
    const draft = Experience(
      title: 'Riset lanjutan',
      description: 'Menambahkan hasil evaluasi.',
      category: ExperienceCategory.fullTime,
    );
    final api = _api((request) async {
      _expectAuthenticatedWrite(request, 'PATCH', _detailPath);
      final body = jsonDecode(request.body) as Map<String, dynamic>;
      expect(body, {
        'title': 'Riset lanjutan',
        'description': 'Menambahkan hasil evaluasi.',
        'category': 'full-time',
        'thumbnail': null,
        'ended_at': null,
      });
      return _jsonResponse({
        ..._fullExperience,
        ...body,
        'category_display': 'Full-Time',
        'is_ongoing': true,
      }, 200);
    });

    final result = await api.updateExperience(
      _experienceId,
      draft,
      token: _token,
    );

    expect(result.title, draft.title);
    expect(result.category, ExperienceCategory.fullTime);
    expect(result.thumbnail, isNull);
    expect(result.endedAt, isNull);
    expect(result.isOngoing, isTrue);
  });

  test('token yang dicabut menghasilkan ApiException 401', () async {
    const draft = Experience(
      title: 'Kegiatan riset',
      description: 'Mencatat pengalaman penelitian.',
      category: ExperienceCategory.research,
    );
    final api = _api((request) async {
      _expectAuthenticatedWrite(request, 'PATCH', _detailPath);
      return _jsonResponse({'detail': 'Invalid token.'}, 401);
    });

    await expectLater(
      api.updateExperience(_experienceId, draft, token: _token),
      throwsA(
        isA<ApiException>()
            .having((error) => error.statusCode, 'statusCode', 401)
            .having(
              (error) => error.message,
              'message',
              contains('Invalid token.'),
            ),
      ),
    );
  });

  test(
    'GET yang gagal menghasilkan ApiException agar bisa dibedakan dari kosong',
    () async {
      final api = _api((request) async {
        _expectPublicGet(request, _listPath);
        return _jsonResponse({'detail': 'Server sedang sibuk.'}, 503);
      });

      await expectLater(
        api.getExperiences(),
        throwsA(
          isA<ApiException>().having(
            (error) => error.statusCode,
            'statusCode',
            503,
          ),
        ),
      );
    },
  );
}
