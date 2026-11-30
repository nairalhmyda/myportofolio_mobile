import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:myportofolio_mobile/main.dart';
import 'package:myportofolio_mobile/screens/project_form.dart';
import 'package:myportofolio_mobile/services/api_client.dart';

ApiClient _mockApiClient(Future<http.Response> Function(http.Request) handler) {
  final client = MockClient(handler);
  addTearDown(client.close);
  return ApiClient(client: client);
}

void main() {
  testWidgets('Beranda menampilkan kartu profil dan menu', (tester) async {
    final apiClient = _mockApiClient((request) async {
      fail('Beranda tidak perlu mengakses API: ${request.url}');
    });
    await tester.pumpWidget(MyApp(apiClient: apiClient));

    expect(find.text('NPM'), findsOneWidget);
    expect(find.text('Name'), findsOneWidget);
    expect(find.text('Class'), findsOneWidget);

    expect(find.text('Lihat Proyek'), findsOneWidget);
    expect(find.text('Tambah Proyek'), findsOneWidget);
    expect(find.text('Login'), findsOneWidget);
  });

  testWidgets('Lihat Proyek mengambil data tanpa login', (tester) async {
    final apiClient = _mockApiClient((request) async {
      expect(request.method, 'GET');
      expect(request.url.path, '/api/v1/projects/');
      expect(request.headers['Authorization'], isNull);
      return http.Response(
        '[{"id":42,"title":"Portofolio","description":"Aplikasi Flutter",'
        '"tech_stack":"Flutter dan Django","year":2026,'
        '"project_url":"https://example.com"}]',
        200,
      );
    });
    await tester.pumpWidget(MyApp(apiClient: apiClient));

    await tester.tap(find.text('Lihat Proyek'));
    await tester.pumpAndSettle();

    expect(find.text('Daftar Proyek'), findsOneWidget);
    expect(find.text('Portofolio'), findsOneWidget);

    await tester.tap(find.text('Portofolio'));
    await tester.pumpAndSettle();

    expect(find.text('Detail Proyek'), findsOneWidget);
    expect(find.text('Portofolio'), findsOneWidget);
    expect(find.byType(Image), findsNothing);
  });

  testWidgets(
    'Kartu Tambah Proyek meminta login dan kartu Logout menghapus sesi',
    (tester) async {
      var logoutRequested = false;
      final apiClient = _mockApiClient((request) async {
        expect(request.method, 'POST');
        if (request.url.path == '/api/v1/auth/token/') {
          return http.Response('{"token":"test-token"}', 200);
        }
        expect(request.url.path, '/api/v1/auth/logout/');
        expect(request.headers['Authorization'], 'Token test-token');
        logoutRequested = true;
        throw http.ClientException('Koneksi terputus');
      });
      await tester.pumpWidget(MyApp(apiClient: apiClient));

      await tester.tap(find.text('Tambah Proyek'));
      await tester.pumpAndSettle();

      expect(find.byType(ProjectFormPage), findsNothing);
      await tester.enterText(find.byType(TextFormField).at(0), 'username');
      await tester.enterText(find.byType(TextFormField).at(1), 'password');
      await tester.tap(find.widgetWithText(ElevatedButton, 'Login'));
      await tester.pumpAndSettle();

      expect(find.byType(ProjectFormPage), findsOneWidget);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();

      await tester.tap(find.text('Logout'));
      await tester.pumpAndSettle();

      expect(logoutRequested, isTrue);
      expect(find.text('Login'), findsOneWidget);
      expect(find.text('Kamu telah logout.'), findsOneWidget);
    },
  );
}
