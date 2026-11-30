import 'dart:convert';

import 'package:http/http.dart' as http;

import '../config.dart';
import '../models/experience.dart';
import '../models/project.dart';

// Menangani error ketika request API gagal.
class ApiException implements Exception {
  const ApiException(this.statusCode, this.message);

  final int statusCode;
  final String message;

  @override
  String toString() => 'ApiException($statusCode): $message';
}

// Menghubungkan aplikasi Flutter dengan REST API Django.
class ApiClient {
  ApiClient({http.Client? client, this.baseUrl = apiBaseUrl})
    : _client = client ?? http.Client();

  final http.Client _client;
  final String baseUrl;

  static const _experiencesPath = '/api/v1/experiences/';

  Uri _uri(String path) =>
      Uri.parse('${baseUrl.replaceFirst(RegExp(r'/+$'), '')}$path');

  String _experiencePath(String id) =>
      '$_experiencesPath${Uri.encodeComponent(id)}/';

  Future<List<Experience>> getExperiences() async {
    final decoded = await _getJson(_experiencesPath) as List<dynamic>;
    return decoded
        .map((item) => Experience.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  Future<Experience> getExperience(String id) async {
    final decoded = await _getJson(_experiencePath(id)) as Map<String, dynamic>;
    return Experience.fromJson(decoded);
  }

  Future<Experience> createExperience(
    Experience experience, {
    required String token,
  }) => _sendExperience('POST', _experiencesPath, experience, token);

  Future<Experience> updateExperience(
    String id,
    Experience experience, {
    required String token,
  }) => _sendExperience('PATCH', _experiencePath(id), experience, token);

  Future<Object?> _getJson(String path) async {
    final response = await _client.get(
      _uri(path),
      headers: const {'Accept': 'application/json'},
    );
    return _decodeJson(response);
  }

  Future<Experience> _sendExperience(
    String method,
    String path,
    Experience experience,
    String token,
  ) async {
    final request = http.Request(method, _uri(path))
      ..headers.addAll({
        'Accept': 'application/json',
        'Content-Type': 'application/json; charset=UTF-8',
        'Authorization': 'Token $token',
      })
      ..body = jsonEncode(experience.toJson());
    final response = await http.Response.fromStream(
      await _client.send(request),
    );
    return Experience.fromJson(_decodeJson(response) as Map<String, dynamic>);
  }

  Object? _decodeJson(http.Response response) {
    _ensureSuccess(response);
    return jsonDecode(utf8.decode(response.bodyBytes));
  }

  // 1. Mengambil semua proyek dari Django.
  Future<List<Project>> getProjects() async {
    final response = await _client.get(
      _uri('/api/v1/projects/'),
      headers: const {'Accept': 'application/json'},
    );

    _ensureSuccess(response);

    final decoded = jsonDecode(response.body) as List<dynamic>;

    return decoded
        .map((item) => Project.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  // 2. Menambahkan proyek baru ke Django.
  Future<Project> createProject(
    Project project, {
    required String token,
  }) async {
    final response = await _client.post(
      _uri('/api/v1/projects/'),
      headers: {
        'Accept': 'application/json',
        'Content-Type': 'application/json; charset=UTF-8',
        'Authorization': 'Token $token',
      },
      body: jsonEncode(project.toJson()),
    );

    _ensureSuccess(response);

    final decoded = jsonDecode(response.body) as Map<String, dynamic>;

    return Project.fromJson(decoded);
  }

  // 3. Login dan mengambil token dari Django.
  Future<String> obtainToken(String username, String password) async {
    final response = await _client.post(
      _uri('/api/v1/auth/token/'),
      headers: const {
        'Accept': 'application/json',
        'Content-Type': 'application/json; charset=UTF-8',
      },
      body: jsonEncode({'username': username, 'password': password}),
    );

    _ensureSuccess(response);

    final decoded = jsonDecode(response.body) as Map<String, dynamic>;

    return decoded['token'] as String;
  }

  // 4. Logout dengan menghapus token di backend.
  Future<void> logout({required String token}) async {
    final response = await _client.post(
      _uri('/api/v1/auth/logout/'),
      headers: {'Accept': 'application/json', 'Authorization': 'Token $token'},
    );

    _ensureSuccess(response);
  }

  // Memeriksa apakah request HTTP berhasil.
  void _ensureSuccess(http.Response response) {
    if (response.statusCode >= 200 && response.statusCode < 300) {
      return;
    }

    throw ApiException(response.statusCode, response.body);
  }
}
