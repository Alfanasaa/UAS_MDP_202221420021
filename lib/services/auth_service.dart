import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/login_response.dart';
import '../models/user_model.dart';
import 'api_service.dart';

class AuthService {
  static const String _keyToken = 'auth_token';
  static const String _keyUser = 'auth_user';
  // Melakukan request login.
  // Menyimpan token dan data pengguna ke SharedPreferences jika sukses.
  Future<LoginResponse> login(String username, String password) async {
    try {
      final response = await ApiService.post('/login', {
        'username': username,
        'password': password,
      });

      late final Map<String, dynamic> json;
      try {
        json = jsonDecode(response.body) as Map<String, dynamic>;
      } on FormatException {
        // Server balas bukan JSON (misal HTML error 500) -> jangan tampilkan mentah ke user
        return LoginResponse(
          status: 'error',
          message: 'Server sedang bermasalah, silakan coba beberapa saat lagi.',
        );
      }

      final loginResponse = LoginResponse.fromJson(json);
      if (loginResponse.status == 'success' &&
          loginResponse.token != null &&
          loginResponse.user != null) {
        await saveSession(loginResponse.token!, loginResponse.user!);
      }
      return loginResponse;
    } catch (e) {
      // Log detail teknis untuk developer, tapi pesan ke user dibuat generik & ramah
      // ignore: avoid_print
      print('AuthService.login error: $e');
      return LoginResponse(
        status: 'error',
        message: 'Gagal menghubungkan ke server. Periksa koneksi internet Anda.',
      );
    }
  }

  // Melakukan request register.
  // Mengembalikan respons dari server tanpa menyimpan sesi secara otomatis.
  Future<LoginResponse> register(
    String name,
    String username,
    String email,
    String password,
  ) async {
    try {
      final response = await ApiService.post('/register', {
        'name': name,
        'username': username,
        'email': email,
        'password': password,
      });

      late final Map<String, dynamic> json;
      try {
        json = jsonDecode(response.body) as Map<String, dynamic>;
      } on FormatException {
        return LoginResponse(
          status: 'error',
          message: 'Server sedang bermasalah, silakan coba beberapa saat lagi.',
        );
      }

      return LoginResponse.fromJson(json);
    } catch (e) {
      // ignore: avoid_print
      print('AuthService.register error: $e');
      return LoginResponse(
        status: 'error',
        message: 'Gagal menghubungkan ke server. Periksa koneksi internet Anda.',
      );
    }
  }

  // Menyimpan sesi aktif ke SharedPreferences.
  Future<void> saveSession(String token, UserModel user) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyToken, token);
    await prefs.setString(_keyUser, jsonEncode(user.toJson()));
  }

  // Memeriksa apakah sesi pengguna saat ini sedang aktif (sudah login).
  Future<bool> isLoggedIn() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.containsKey(_keyToken);
  }

  // Mengambil data detail pengguna yang disimpan di sesi lokal.
  Future<UserModel?> getUser() async {
    final prefs = await SharedPreferences.getInstance();
    final userJson = prefs.getString(_keyUser);
    if (userJson == null) return null;
    try {
      return UserModel.fromJson(jsonDecode(userJson));
    } catch (_) {
      return null;
    }
  }

  // Mengambil token autentikasi yang disimpan di sesi lokal.
  Future<String?> getToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_keyToken);
  }

  // Menghapus variabel sesi aktif (proses logout).
  Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_keyToken);
    await prefs.remove(_keyUser);
  }
}