import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../models/models.dart';

class ApiService {
  static const String baseUrl =
      'https://backend-eraport-production.up.railway.app/api';

  // =================== TOKEN HELPERS ===================
  static Future<String?> _getToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('token');
  }

  static Future<Map<String, String>> _headers() async {
    final token = await _getToken();
    return {
      'Content-Type': 'application/json',
      'Accept': 'application/json',
      if (token != null) 'Authorization': 'Bearer $token',
    };
  }

  /// Safely extract list from response — handles both `[...]` and `{"data":[...]}`
  static List<dynamic> _extractList(dynamic body) {
    if (body is List) return body;
    if (body is Map) return (body['data'] ?? body['items'] ?? []) as List;
    return [];
  }

  /// Safely extract single object from response — handles both `{...}` and `{"data":{...}}`
  static Map<String, dynamic> _extractMap(dynamic body) {
    if (body is Map) {
      if (body.containsKey('data') && body['data'] is Map) {
        return Map<String, dynamic>.from(body['data'] as Map);
      }
      return Map<String, dynamic>.from(body);
    }
    return {};
  }

  static void _checkStatus(http.Response res, [String? context]) {
    if (res.statusCode < 200 || res.statusCode >= 300) {
      String msg = 'HTTP ${res.statusCode}';
      try {
        final body = jsonDecode(res.body);
        msg = body['message'] ?? msg;
      } catch (_) {}
      throw Exception('${context ?? 'API Error'}: $msg');
    }
  }

  // =================== AUTH ===================
  static Future<AuthResponse> login(String email, String password, String role) async {
    final res = await http.post(
      Uri.parse('$baseUrl/login'),
      headers: {'Content-Type': 'application/json', 'Accept': 'application/json'},
      body: jsonEncode({'email': email, 'password': password, 'role': role}),
    );
    _checkStatus(res, 'Login');
    return AuthResponse.fromJson(jsonDecode(res.body));
  }

  static Future<void> logout() async {
    final headers = await _headers();
    await http.post(Uri.parse('$baseUrl/logout'), headers: headers);
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
  }

  static Future<User> getMe() async {
    final res = await http.get(Uri.parse('$baseUrl/me'), headers: await _headers());
    _checkStatus(res, 'Get Me');
    return User.fromJson(jsonDecode(res.body)['data'] ?? jsonDecode(res.body));
  }

  /// Alias for getMe() — backward compatibility with screens calling getProfile()
  static Future<User> getProfile() => getMe();

  // =================== SETTINGS ===================
  static Future<Map<String, String>> getSettings() async {
    final res = await http.get(Uri.parse('$baseUrl/settings'), headers: await _headers());
    _checkStatus(res, 'Get Settings');
    final data = jsonDecode(res.body)['data'] as Map<String, dynamic>;
    return data.map((k, v) => MapEntry(k, v?.toString() ?? ''));
  }

  static Future<void> updateSettings(Map<String, String> settings) async {
    final res = await http.put(
      Uri.parse('$baseUrl/settings'),
      headers: await _headers(),
      body: jsonEncode(settings),
    );
    _checkStatus(res, 'Update Settings');
  }

  // =================== SISWA ===================
  static Future<List<Siswa>> getSiswa() async {
    final res = await http.get(Uri.parse('$baseUrl/siswa'), headers: await _headers());
    _checkStatus(res, 'Get Siswa');
    return _extractList(jsonDecode(res.body)).map((e) => Siswa.fromJson(e)).toList();
  }

  static Future<Siswa> getSiswaById(dynamic id) async {
    final res = await http.get(Uri.parse('$baseUrl/siswa/$id'), headers: await _headers());
    _checkStatus(res, 'Get Siswa Detail');
    return Siswa.fromJson(_extractMap(jsonDecode(res.body)));
  }

  static Future<Siswa> createSiswa(Map<String, dynamic> data) async {
    final payload = Map<String, dynamic>.from(data);
    if (payload.containsKey('nama_orang_tua')) {
      payload['nama_ortu'] = payload.remove('nama_orang_tua');
    }
    final res = await http.post(
      Uri.parse('$baseUrl/siswa'),
      headers: await _headers(),
      body: jsonEncode(payload),
    );
    _checkStatus(res, 'Create Siswa');
    return Siswa.fromJson(_extractMap(jsonDecode(res.body)));
  }

  static Future<Siswa> updateSiswa(dynamic id, Map<String, dynamic> data) async {
    final payload = Map<String, dynamic>.from(data);
    if (payload.containsKey('nama_orang_tua')) {
      payload['nama_ortu'] = payload.remove('nama_orang_tua');
    }
    final res = await http.put(
      Uri.parse('$baseUrl/siswa/$id'),
      headers: await _headers(),
      body: jsonEncode(payload),
    );
    _checkStatus(res, 'Update Siswa');
    return Siswa.fromJson(_extractMap(jsonDecode(res.body)));
  }

  static Future<void> deleteSiswa(dynamic id) async {
    final res = await http.delete(Uri.parse('$baseUrl/siswa/$id'), headers: await _headers());
    _checkStatus(res, 'Delete Siswa');
  }

  // =================== MATA PELAJARAN ===================
  static Future<List<MataPelajaran>> getMapel() async {
    final res = await http.get(Uri.parse('$baseUrl/mapel'), headers: await _headers());
    _checkStatus(res, 'Get Mapel');
    return _extractList(jsonDecode(res.body)).map((e) => MataPelajaran.fromJson(e)).toList();
  }

  static Future<Map<String, dynamic>> createMapel(Map<String, dynamic> data) async {
    final res = await http.post(
      Uri.parse('$baseUrl/mapel'),
      headers: await _headers(),
      body: jsonEncode(data),
    );
    _checkStatus(res, 'Create Mapel');
    return jsonDecode(res.body);
  }

  static Future<Map<String, dynamic>> updateMapel(dynamic id, Map<String, dynamic> data) async {
    final res = await http.put(
      Uri.parse('$baseUrl/mapel/$id'),
      headers: await _headers(),
      body: jsonEncode(data),
    );
    _checkStatus(res, 'Update Mapel');
    return jsonDecode(res.body);
  }

  static Future<void> deleteMapel(dynamic id) async {
    final res = await http.delete(Uri.parse('$baseUrl/mapel/$id'), headers: await _headers());
    _checkStatus(res, 'Delete Mapel');
  }

  // =================== TUJUAN PEMBELAJARAN ===================
  static Future<List<TujuanPembelajaran>> getTP(dynamic mapelId) async {
    final res = await http.get(Uri.parse('$baseUrl/mapel/$mapelId/tp'), headers: await _headers());
    _checkStatus(res, 'Get TP');
    return _extractList(jsonDecode(res.body)).map((e) => TujuanPembelajaran.fromJson(e)).toList();
  }

  static Future<Map<String, dynamic>> createTP(dynamic mapelId, Map<String, dynamic> data) async {
    final res = await http.post(
      Uri.parse('$baseUrl/mapel/$mapelId/tp'),
      headers: await _headers(),
      body: jsonEncode(data),
    );
    _checkStatus(res, 'Create TP');
    return jsonDecode(res.body);
  }

  static Future<Map<String, dynamic>> updateTP(dynamic mapelId, dynamic tpId, Map<String, dynamic> data) async {
    final res = await http.put(
      Uri.parse('$baseUrl/mapel/$mapelId/tp/$tpId'),
      headers: await _headers(),
      body: jsonEncode(data),
    );
    _checkStatus(res, 'Update TP');
    return jsonDecode(res.body);
  }

  static Future<void> deleteTP(dynamic mapelId, dynamic tpId) async {
    final res = await http.delete(Uri.parse('$baseUrl/mapel/$mapelId/tp/$tpId'), headers: await _headers());
    _checkStatus(res, 'Delete TP');
  }

  // =================== NILAI ===================
  static Future<List<Nilai>> getNilai({dynamic siswaId, dynamic mapelId, String? tahunAjaran, String? semester}) async {
    final params = <String, String>{};
    if (siswaId != null) params['siswa_id'] = siswaId.toString();
    if (mapelId != null) params['mapel_id'] = mapelId.toString();
    if (tahunAjaran != null) params['tahun_ajaran'] = tahunAjaran;
    if (semester != null) params['semester'] = semester;
    final uri = Uri.parse('$baseUrl/nilai').replace(queryParameters: params);
    final res = await http.get(uri, headers: await _headers());
    _checkStatus(res, 'Get Nilai');
    return _extractList(jsonDecode(res.body)).map((e) => Nilai.fromJson(e)).toList();
  }

  /// Alias for createNilai() — backward compatibility with screens calling saveNilai()
  static Future<Nilai> saveNilai(Map<String, dynamic> data) => createNilai(data);

  static Future<Nilai> createNilai(Map<String, dynamic> data) async {
    final res = await http.post(
      Uri.parse('$baseUrl/nilai'),
      headers: await _headers(),
      body: jsonEncode(data),
    );
    _checkStatus(res, 'Create Nilai');
    return Nilai.fromJson(_extractMap(jsonDecode(res.body)));
  }

  static Future<Nilai> updateNilai(dynamic id, Map<String, dynamic> data) async {
    final res = await http.put(
      Uri.parse('$baseUrl/nilai/$id'),
      headers: await _headers(),
      body: jsonEncode(data),
    );
    _checkStatus(res, 'Update Nilai');
    return Nilai.fromJson(_extractMap(jsonDecode(res.body)));
  }

  static Future<void> deleteNilai(dynamic id) async {
    final res = await http.delete(Uri.parse('$baseUrl/nilai/$id'), headers: await _headers());
    _checkStatus(res, 'Delete Nilai');
  }

  // =================== NARASI ===================
  static Future<List<NarasiCapaian>> getNarasi({dynamic siswaId, dynamic mapelId}) async {
    final params = <String, String>{};
    if (siswaId != null) params['siswa_id'] = siswaId.toString();
    if (mapelId != null) params['mapel_id'] = mapelId.toString();
    final uri = Uri.parse('$baseUrl/narasi').replace(queryParameters: params);
    final res = await http.get(uri, headers: await _headers());
    _checkStatus(res, 'Get Narasi');
    return _extractList(jsonDecode(res.body)).map((e) => NarasiCapaian.fromJson(e)).toList();
  }

  static Future<NarasiCapaian> generateNarasi(dynamic siswaId, dynamic mapelId) async {
    final res = await http.post(
      Uri.parse('$baseUrl/narasi/generate'),
      headers: await _headers(),
      body: jsonEncode({'siswa_id': siswaId, 'mapel_id': mapelId}),
    );
    _checkStatus(res, 'Generate Narasi');
    return NarasiCapaian.fromJson(_extractMap(jsonDecode(res.body)));
  }

  static Future<NarasiCapaian> updateNarasi(dynamic id, String narasi) async {
    final res = await http.put(
      Uri.parse('$baseUrl/narasi/$id'),
      headers: await _headers(),
      body: jsonEncode({'narasi': narasi}),
    );
    _checkStatus(res, 'Update Narasi');
    return NarasiCapaian.fromJson(_extractMap(jsonDecode(res.body)));
  }

  static Future<NarasiCapaian> approveNarasi(dynamic id) async {
    // Backend uses PUT /narasi/{id}/approve
    final res = await http.put(
      Uri.parse('$baseUrl/narasi/$id/approve'),
      headers: await _headers(),
    );
    _checkStatus(res, 'Approve Narasi');
    return NarasiCapaian.fromJson(_extractMap(jsonDecode(res.body)));
  }

  // =================== ATURAN PREDIKAT ===================
  static Future<List<AturanPredikat>> getAturanPredikat() async {
    final res = await http.get(Uri.parse('$baseUrl/aturan-predikat'), headers: await _headers());
    _checkStatus(res, 'Get Aturan Predikat');
    return _extractList(jsonDecode(res.body)).map((e) => AturanPredikat.fromJson(e)).toList();
  }

  // Raw Map version for admin screen
  static Future<List<Map<String, dynamic>>> getAturanPredikatRaw() async {
    final res = await http.get(Uri.parse('$baseUrl/aturan-predikat'), headers: await _headers());
    _checkStatus(res, 'Get Aturan Predikat');
    return _extractList(jsonDecode(res.body)).cast<Map<String, dynamic>>();
  }

  static Future<Map<String, dynamic>> createAturanPredikat(Map<String, dynamic> data) async {
    final res = await http.post(
      Uri.parse('$baseUrl/aturan-predikat'),
      headers: await _headers(),
      body: jsonEncode(data),
    );
    _checkStatus(res, 'Create Aturan Predikat');
    return jsonDecode(res.body);
  }

  static Future<Map<String, dynamic>> updateAturanPredikat(dynamic id, Map<String, dynamic> data) async {
    final res = await http.put(
      Uri.parse('$baseUrl/aturan-predikat/$id'),
      headers: await _headers(),
      body: jsonEncode(data),
    );
    _checkStatus(res, 'Update Aturan Predikat');
    return jsonDecode(res.body);
  }

  static Future<void> deleteAturanPredikat(dynamic id) async {
    final res = await http.delete(Uri.parse('$baseUrl/aturan-predikat/$id'), headers: await _headers());
    _checkStatus(res, 'Delete Aturan Predikat');
  }

  static Future<void> resetAturanPredikatDefault() async {
    final res = await http.post(
      Uri.parse('$baseUrl/aturan-predikat/reset-default'),
      headers: await _headers(),
    );
    _checkStatus(res, 'Reset Aturan Predikat');
  }

  // =================== USER MANAGEMENT ===================
  static Future<List<Map<String, dynamic>>> getUsers({String? role}) async {
    final params = <String, String>{};
    if (role != null) params['role'] = role;
    final uri = Uri.parse('$baseUrl/users').replace(queryParameters: params);
    final res = await http.get(uri, headers: await _headers());
    _checkStatus(res, 'Get Users');
    return _extractList(jsonDecode(res.body)).cast<Map<String, dynamic>>();
  }

  static Future<Map<String, dynamic>> createUser(Map<String, dynamic> data) async {
    final res = await http.post(
      Uri.parse('$baseUrl/users'),
      headers: await _headers(),
      body: jsonEncode(data),
    );
    _checkStatus(res, 'Create User');
    return jsonDecode(res.body);
  }

  static Future<Map<String, dynamic>> updateUser(dynamic id, Map<String, dynamic> data) async {
    final res = await http.put(
      Uri.parse('$baseUrl/users/$id'),
      headers: await _headers(),
      body: jsonEncode(data),
    );
    _checkStatus(res, 'Update User');
    return jsonDecode(res.body);
  }

  static Future<void> deleteUser(dynamic id) async {
    final res = await http.delete(Uri.parse('$baseUrl/users/$id'), headers: await _headers());
    _checkStatus(res, 'Delete User');
  }

  static Future<void> resetPasswordUser(dynamic id, String password) async {
    final res = await http.post(
      Uri.parse('$baseUrl/users/$id/reset-password'),
      headers: await _headers(),
      body: jsonEncode({'password': password, 'password_confirmation': password}),
    );
    _checkStatus(res, 'Reset Password');
  }
}
