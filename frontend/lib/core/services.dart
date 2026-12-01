import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:cookie_jar/cookie_jar.dart';
import 'package:dio/dio.dart';
import 'package:dio_cookie_manager/dio_cookie_manager.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'config.dart';
import 'models.dart';

class AppServices {
  AppServices._(this.api, this.local, this.connectivity);

  final ApiClient api;
  final LocalStore local;
  final Connectivity connectivity;

  static Future<AppServices> create() async {
    final prefs = await SharedPreferences.getInstance();
    final directory = await getApplicationSupportDirectory();
    final jar = PersistCookieJar(
      storage: FileStorage('${directory.path}${Platform.pathSeparator}cookies'),
    );
    return AppServices._(
      ApiClient(jar),
      LocalStore(prefs),
      Connectivity(),
    );
  }
}

class ApiClient {
  ApiClient(this.jar)
      : dio = Dio(
          BaseOptions(
            baseUrl: AppConfig.baseUrl,
            connectTimeout: const Duration(seconds: 12),
            receiveTimeout: const Duration(seconds: 18),
            headers: {
              'Accept': 'application/json',
              // Flutter native clients do not always add Origin automatically.
              // Better Auth validates this exact value against trustedOrigins.
              'Origin': AppConfig.clientOrigin,
            },
          ),
        ) {
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          // Options supplied by individual calls can replace default headers.
          // Enforce the trusted native origin for every auth and API request.
          options.headers['Origin'] = AppConfig.clientOrigin;
          options.headers['Accept'] = 'application/json';
          handler.next(options);
        },
      ),
    );
    dio.interceptors.add(CookieManager(jar));
  }

  final Dio dio;
  final CookieJar jar;

  Future<void> clearCookies() => jar.deleteAll();

  Future<dynamic> upload(
    String path,
    String filePath,
    String fileName, {
    String method = 'POST',
    Map<String, dynamic> fields = const {},
    String fieldName = 'file',
    Map<String, dynamic>? headers,
  }) async {
    final form = FormData.fromMap({
      ...fields,
      fieldName: await MultipartFile.fromFile(filePath, filename: fileName),
    });
    try {
      final response = await dio.request<dynamic>(
        path,
        data: form,
        options: Options(method: method, headers: headers),
      );
      final data = response.data;
      if (data is Map && data.containsKey('data')) return data['data'];
      return data;
    } on DioException catch (error) {
      final response = error.response?.data;
      final message = response is Map
          ? '${response['message'] ?? error.message}'
          : error.message ?? 'ফাইল upload করা যায়নি';
      throw ApiException(message, statusCode: error.response?.statusCode);
    }
  }

  Future<dynamic> uploadMultiple(
    String path, {
    required String method,
    required Map<String, String> filePaths,
    required Map<String, String> fileNames,
    Map<String, dynamic> fields = const {},
    Map<String, dynamic>? headers,
  }) async {
    final form = FormData.fromMap(fields);
    for (final entry in filePaths.entries) {
      form.files.add(
        MapEntry(
          entry.key,
          await MultipartFile.fromFile(
            entry.value,
            filename: fileNames[entry.key] ?? entry.value,
          ),
        ),
      );
    }
    try {
      final response = await dio.request<dynamic>(
        path,
        data: form,
        options: Options(method: method, headers: headers),
      );
      final data = response.data;
      if (data is Map && data.containsKey('data')) return data['data'];
      return data;
    } on DioException catch (error) {
      final response = error.response?.data;
      final message = response is Map
          ? '${response['message'] ?? error.message}'
          : error.message ?? 'ফাইল upload করা যায়নি';
      throw ApiException(message, statusCode: error.response?.statusCode);
    }
  }

  Future<dynamic> request(
    String method,
    String path, {
    Json? body,
    Map<String, dynamic>? query,
    Map<String, dynamic>? headers,
  }) async {
    try {
      final response = await dio.request<dynamic>(
        path,
        data: body,
        queryParameters: query,
        options: Options(method: method, headers: headers),
      );
      final data = response.data;
      if (data is Map && data.containsKey('data')) return data['data'];
      return data;
    } on DioException catch (error) {
      final response = error.response?.data;
      final message = response is Map
          ? '${response['message'] ?? error.message}'
          : error.message ?? 'সার্ভারের সাথে যোগাযোগ করা যায়নি';
      throw ApiException(message, statusCode: error.response?.statusCode);
    }
  }
}

class ApiException implements Exception {
  const ApiException(this.message, {this.statusCode});
  final String message;
  final int? statusCode;
  @override
  String toString() => message;
}

class LocalStore {
  LocalStore(this._prefs);
  final SharedPreferences _prefs;

  bool get hasSession => _prefs.getBool('has_session') ?? false;
  Future<void> setHasSession(bool value) => _prefs.setBool('has_session', value);

  Json? readJson(String key) {
    final value = _prefs.getString('cache_$key');
    if (value == null) return null;
    final decoded = jsonDecode(value);
    return decoded is Map ? Map<String, dynamic>.from(decoded) : null;
  }

  List<dynamic> readList(String key) {
    final value = _prefs.getString('cache_$key');
    if (value == null) return const [];
    final decoded = jsonDecode(value);
    return decoded is List ? decoded : const [];
  }

  Future<void> cache(String key, dynamic value) =>
      _prefs.setString('cache_$key', jsonEncode(value));

  List<PendingRequest> get queue {
    final raw = _prefs.getString('offline_queue');
    if (raw == null) return [];
    return (jsonDecode(raw) as List)
        .map((item) => PendingRequest.fromJson(Map<String, dynamic>.from(item)))
        .toList();
  }

  Future<void> addToQueue(
    String method,
    String path,
    Json body, {
    String? requestId,
  }) async {
    final items = queue
      ..add(
        PendingRequest(
          id: requestId ?? DateTime.now().microsecondsSinceEpoch.toString(),
          method: method,
          path: path,
          body: body,
          createdAt: DateTime.now(),
        ),
      );
    await saveQueue(items);
  }

  Future<void> saveQueue(List<PendingRequest> items) => _prefs.setString(
        'offline_queue',
        jsonEncode(items.map((item) => item.toJson()).toList()),
      );

  Future<void> clearSession() async {
    await _prefs.setBool('has_session', false);
    await _prefs.remove('cache_user');
  }
}

