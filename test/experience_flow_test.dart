import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:myportofolio_mobile/main.dart';
import 'package:myportofolio_mobile/screens/experience_form.dart';
import 'package:myportofolio_mobile/screens/login_screen.dart';
import 'package:myportofolio_mobile/services/api_client.dart';

const _listPath = '/api/v1/experiences/';
const _id = 'a048b3f4-07c1-4c6a-8ac0-5c29543b2b22';
const _detailPath = '$_listPath$_id/';
const _tokenPath = '/api/v1/auth/token/';
const _logoutPath = '/api/v1/auth/logout/';
const _title = 'Asisten Riset';
const _description = 'Mencatat dan menganalisis hasil eksperimen.';

Map<String, Object?> _experience({String title = _title}) => {
  'id': _id,
  'title': title,
  'description': _description,
  'category': 'internship',
  'category_display': 'Internship',
  'thumbnail': null,
  'started_at': '2026-11-01T01:00:00Z',
  'ended_at': null,
  'is_ongoing': true,
  'star_count': 1,
  'is_starred': false,
  'starred_by_names': ['tester'],
};

http.Response _jsonResponse(Object value, int status) => http.Response(
  jsonEncode(value),
  status,
  headers: const {'content-type': 'application/json; charset=utf-8'},
);

Future<void> _startApp(
  WidgetTester tester,
  Future<http.Response> Function(http.Request) handler,
) async {
  final client = MockClient(handler);
  addTearDown(client.close);
  await tester.pumpWidget(MyApp(apiClient: ApiClient(client: client)));
}

Finder _field(String label) => find.byWidgetPredicate(
  (widget) => widget is TextField && widget.decoration?.labelText == label,
);

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Future<void> _saveAndConfirm(WidgetTester tester) async {
  await _tap(tester, find.text('Simpan'));
  expect(find.text('Pengalaman berhasil disimpan'), findsOneWidget);
  await _tap(tester, find.text('OK'));
}

Future<void> _login(WidgetTester tester) async {
  expect(find.byType(LoginScreen), findsOneWidget);
  await tester.enterText(_field('Username'), 'tester');
  await tester.enterText(_field('Password'), 'example-password');
  await _tap(tester, find.widgetWithText(ElevatedButton, 'Login'));
}

void _expectLoginRequest(http.Request request) {
  expect(request.method, 'POST');
  expect(jsonDecode(request.body), {
    'username': 'tester',
    'password': 'example-password',
  });
}

void main() {
  testWidgets('kartu Experience membuka daftar dan detail publik', (
    tester,
  ) async {
    final requestedPaths = <String>[];
    await _startApp(tester, (request) async {
      expect(request.method, 'GET');
      expect(request.headers['Authorization'], isNull);
      requestedPaths.add(request.url.path);
      return switch (request.url.path) {
        _listPath => _jsonResponse([_experience()], 200),
        _detailPath => _jsonResponse(_experience(), 200),
        _ => fail('Path tidak diharapkan ${request.url.path}'),
      };
    });

    await _tap(tester, find.text('Lihat Pengalaman'));
    expect(find.text('Daftar Pengalaman'), findsOneWidget);
    expect(find.byType(LoginScreen), findsNothing);
    expect(requestedPaths, [_listPath]);

    await _tap(tester, find.text(_title));
    expect(find.text('Detail Pengalaman'), findsOneWidget);
    expect(find.text(_title), findsOneWidget);
    expect(find.textContaining(_description), findsOneWidget);
    expect(requestedPaths, [_listPath, _detailPath]);
  });

  testWidgets(
    'daftar dari drawer mendukung loading, Retry, kosong, dan refresh',
    (tester) async {
      final firstResponse = Completer<http.Response>();
      var listRequests = 0;
      await _startApp(tester, (request) async {
        expect(request.method, 'GET');
        expect(request.url.path, _listPath);
        return switch (++listRequests) {
          1 => firstResponse.future,
          2 => _jsonResponse([], 200),
          3 => _jsonResponse([_experience()], 200),
          _ => fail('Daftar diminta ulang tanpa aksi pengguna'),
        };
      });

      await _tap(tester, find.byTooltip('Open navigation menu'));
      await tester.tap(
        find.descendant(
          of: find.byType(Drawer),
          matching: find.text('Lihat Pengalaman'),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(listRequests, 1);

      firstResponse.complete(_jsonResponse({'detail': 'Offline'}, 503));
      await tester.pumpAndSettle();
      await _tap(tester, find.text('Coba Lagi'));
      expect(find.text('Belum ada pengalaman.'), findsOneWidget);
      expect(listRequests, 2);

      await tester.drag(
        find.descendant(
          of: find.byType(RefreshIndicator),
          matching: find.byType(Scrollable),
        ),
        const Offset(0, 400),
      );
      await tester.pumpAndSettle();
      expect(find.text(_title), findsOneWidget);
      expect(listRequests, 3);
    },
  );

  testWidgets('POST meminta login ulang pada 401 dan menyegarkan daftar', (
    tester,
  ) async {
    var loginCount = 0;
    var listRequests = 0;
    var created = false;
    final postTokens = <String?>[];
    final logoutTokens = <String?>[];
    await _startApp(tester, (request) async {
      if (request.url.path == _tokenPath) {
        _expectLoginRequest(request);
        return _jsonResponse({'token': 'token-${++loginCount}'}, 200);
      }
      if (request.url.path == _logoutPath) {
        expect(request.method, 'POST');
        logoutTokens.add(request.headers['Authorization']);
        return _jsonResponse({'detail': 'Invalid token.'}, 401);
      }
      expect(request.url.path, _listPath);
      if (request.method == 'GET') {
        expect(request.headers['Authorization'], isNull);
        listRequests++;
        return _jsonResponse(created ? [_experience()] : [], 200);
      }
      expect(request.method, 'POST');
      postTokens.add(request.headers['Authorization']);
      expect(jsonDecode(request.body), containsPair('title', _title));
      expect(
        jsonDecode(request.body),
        containsPair('description', _description),
      );
      expect(jsonDecode(request.body), containsPair('category', 'internship'));
      if (postTokens.length == 1) {
        return _jsonResponse({'detail': 'Invalid token.'}, 401);
      }
      created = true;
      return _jsonResponse(_experience(), 201);
    });

    await _tap(tester, find.text('Lihat Pengalaman'));
    expect(find.text('Belum ada pengalaman.'), findsOneWidget);
    await _tap(tester, find.byTooltip('Tambah Pengalaman'));
    expect(find.byType(ExperienceFormPage), findsNothing);
    await _login(tester);
    expect(find.byType(ExperienceFormPage), findsOneWidget);

    await tester.enterText(_field('Nama Kegiatan'), _title);
    await tester.enterText(_field('Deskripsi Pengalaman'), _description);
    await _tap(tester, find.text('Kategori'));
    await _tap(tester, find.text('Magang').last);

    await _tap(tester, find.text('Simpan'));
    expect(find.byType(LoginScreen), findsOneWidget);
    expect(postTokens, ['Token token-1']);
    expect(logoutTokens, ['Token token-1']);
    await _login(tester);
    expect(postTokens, ['Token token-1']);

    await _saveAndConfirm(tester);
    expect(postTokens, ['Token token-1', 'Token token-2']);
    expect(find.text('Daftar Pengalaman'), findsOneWidget);
    expect(find.text(_title), findsOneWidget);
    expect(listRequests, 2);
  });

  testWidgets('PATCH terlindungi dan pembaruan muncul pada detail dan daftar', (
    tester,
  ) async {
    const updatedTitle = 'Koordinator Riset';
    var title = _title;
    var patchRequests = 0;
    await _startApp(tester, (request) async {
      if (request.url.path == _tokenPath) {
        _expectLoginRequest(request);
        return _jsonResponse({'token': 'editor-token'}, 200);
      }
      if (request.method == 'PATCH') {
        expect(request.url.path, _detailPath);
        expect(request.headers['Authorization'], 'Token editor-token');
        expect(jsonDecode(request.body), containsPair('title', updatedTitle));
        patchRequests++;
        title = updatedTitle;
        return _jsonResponse(_experience(title: title), 200);
      }
      expect(request.method, 'GET');
      expect(request.headers['Authorization'], isNull);
      return switch (request.url.path) {
        _listPath => _jsonResponse([_experience(title: title)], 200),
        _detailPath => _jsonResponse(_experience(title: title), 200),
        _ => fail('Path tidak diharapkan ${request.url.path}'),
      };
    });

    await _tap(tester, find.text('Lihat Pengalaman'));
    await _tap(tester, find.text(_title));
    await _tap(tester, find.byTooltip('Edit Pengalaman'));
    await _login(tester);
    expect(find.byType(ExperienceFormPage), findsOneWidget);
    expect(
      tester.widget<TextField>(_field('Nama Kegiatan')).controller?.text,
      _title,
    );

    await tester.enterText(_field('Nama Kegiatan'), updatedTitle);
    await _saveAndConfirm(tester);
    expect(find.text('Detail Pengalaman'), findsOneWidget);
    expect(find.text(updatedTitle), findsOneWidget);
    expect(patchRequests, 1);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Daftar Pengalaman'), findsOneWidget);
    expect(find.text(updatedTitle), findsOneWidget);
  });
}
