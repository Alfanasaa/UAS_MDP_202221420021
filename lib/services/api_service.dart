import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:http/http.dart' as http;

class ApiService {
  // Mengambil Base URL untuk Express.js API
  //
  // PENTING soal .env:
  // - Emulator Android : API_URL=http://localhost:3000/api  (default, auto-diganti ke 10.0.2.2)
  // - HP FISIK          : API_URL harus diisi IP LAN laptop, misal http://192.168.1.5:3000/api
  //                        (HP dan laptop wajib satu jaringan WiFi yang sama)
  //   Kalau perlu mematikan auto-replace 10.0.2.2 secara eksplisit, tambahkan baris:
  //   USE_ANDROID_EMULATOR=false  di file .env
  static String get baseUrl {
    // Membaca URL dari file konfigurasi .env, default ke localhost jika kosong
    String url = dotenv.env['API_URL'] ?? 'http://localhost:3000/api';

    // 10.0.2.2 HANYA valid untuk emulator Android (alias loopback host machine).
    // Di HP fisik, 10.0.2.2 tidak ada artinya sama sekali -> request selalu gagal.
    // Makanya replace ini hanya dilakukan kalau memang ditandai berjalan di emulator.
    final bool useEmulatorLoopback =
        (dotenv.env['USE_ANDROID_EMULATOR'] ?? 'true').toLowerCase() == 'true';

    if (!kIsWeb && Platform.isAndroid && useEmulatorLoopback) {
      url = url.replaceAll('localhost', '10.0.2.2');
      url = url.replaceAll('127.0.0.1', '10.0.2.2');
    }
    return url;
  }

  // Helper internal untuk mencetak log request ke terminal
  static void _logRequest(
    String method,
    Uri url,
    Map<String, String> headers,
    String? body,
  ) {
    if (kDebugMode) {
      print('========================================================');
      print('HTTP $method REQUEST: $url');
      print('HEADERS: $headers');
      if (body != null && body.isNotEmpty) {
        print('BODY: $body');
      }
      print('========================================================');
    }
  }

  // Helper internal untuk mencetak log response ke terminal
  static void _logResponse(Uri url, http.Response response) {
    if (kDebugMode) {
      print('========================================================');
      print('HTTP RESPONSE (${response.statusCode}) FROM: $url');
      print('RESPONSE BODY: ${response.body}');
      print('========================================================');
    }
  }

  // Mengirim request GET dengan logging terminal yang seragam
  static Future<http.Response> get(
    String endpoint, {
    Map<String, String>? headers,
  }) async {
    final url = Uri.parse('$baseUrl$endpoint');
    final combinedHeaders = {'Content-Type': 'application/json', ...?headers};
    _logRequest('GET', url, combinedHeaders, null);
    final response = await http.get(url, headers: combinedHeaders);
    _logResponse(url, response);
    return response;
  }

  // Mengirim request POST dengan logging terminal yang seragam
  static Future<http.Response> post(
    String endpoint,
    Map<String, dynamic> body, {
    Map<String, String>? headers,
  }) async {
    final url = Uri.parse('$baseUrl$endpoint');
    final combinedHeaders = {'Content-Type': 'application/json', ...?headers};
    final bodyString = jsonEncode(body);
    _logRequest('POST', url, combinedHeaders, bodyString);
    final response = await http.post(
      url,
      headers: combinedHeaders,
      body: bodyString,
    );
    _logResponse(url, response);
    return response;
  }
}