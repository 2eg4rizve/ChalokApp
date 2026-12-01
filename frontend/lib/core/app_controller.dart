import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart';

import 'config.dart';
import 'models.dart';
import 'services.dart';

enum AppStatus { booting, signedOut, ready }

class AppController extends ChangeNotifier {
  AppController(this.services);

  final AppServices services;
  AppStatus status = AppStatus.booting;
  AppUser? user;
  bool isOnline = true;
  bool isSyncing = false;
  bool darkMode = false;
  int navigationIndex = 0;
  String? selectedGarageId;
  StreamSubscription<List<ConnectivityResult>>? _connectivitySubscription;

  int get pendingCount => services.local.queue.length;

  Future<void> bootstrap() async {
    final result = await services.connectivity.checkConnectivity();
    isOnline = !result.contains(ConnectivityResult.none);
    _connectivitySubscription = services.connectivity.onConnectivityChanged.listen(
      (event) {
        isOnline = !event.contains(ConnectivityResult.none);
        notifyListeners();
        if (isOnline) syncPending();
      },
    );

    final cached = services.local.readJson('user');
    if (cached != null) user = AppUser.fromJson(cached);
    if (services.local.hasSession) {
      if (isOnline) {
        try {
          final data = await services.api.request('GET', ApiPaths.session);
          final sessionUser = data is Map ? data['user'] : null;
          if (sessionUser is Map) {
            user = AppUser.fromJson(Map<String, dynamic>.from(sessionUser));
            await services.local.cache('user', sessionUser);
            await refreshUser(notify: false);
          }
        } catch (_) {
          // Retain a valid cached session for offline-first access.
        }
      }
      status = user == null ? AppStatus.signedOut : AppStatus.ready;
    } else {
      status = AppStatus.signedOut;
    }
    notifyListeners();
    if (status == AppStatus.ready && isOnline) syncPending();
  }

  Future<String?> signIn(String email, String password) async {
    try {
      final result = await services.api.request(
        'POST',
        ApiPaths.signIn,
        body: {'email': email.trim(), 'password': password},
      );
      final rawUser = result is Map ? result['user'] : null;
      if (rawUser is! Map) return 'লগইন response-এ user পাওয়া যায়নি';
      user = AppUser.fromJson(Map<String, dynamic>.from(rawUser));
      await services.local.cache('user', rawUser);
      await refreshUser(notify: false);
      await services.local.setHasSession(true);
      status = AppStatus.ready;
      notifyListeners();
      return null;
    } catch (error) {
      return '$error';
    }
  }

  Future<String?> register(Json body) async {
    try {
      await services.api.request('POST', ApiPaths.register, body: body);
      return null;
    } catch (error) {
      return '$error';
    }
  }

  Future<String?> requestPasswordReset(String email) async {
    try {
      await services.api.request(
        'POST',
        ApiPaths.requestPasswordReset,
        body: {
          'email': email.trim(),
          'redirectTo': AppConfig.clientOrigin,
        },
      );
      return null;
    } catch (error) {
      return '$error';
    }
  }

  Future<String?> resetPassword(String token, String newPassword) async {
    try {
      await services.api.request(
        'POST',
        ApiPaths.resetPassword,
        body: {'token': token.trim(), 'newPassword': newPassword},
      );
      return null;
    } catch (error) {
      return '$error';
    }
  }

  Future<void> signOut() async {
    if (isOnline) {
      try {
        await services.api.request('POST', ApiPaths.signOut);
      } catch (_) {}
    }
    await services.api.clearCookies();
    user = null;
    navigationIndex = 0;
    selectedGarageId = null;
    status = AppStatus.signedOut;
    await services.local.clearSession();
    notifyListeners();
  }

  Future<bool> refreshUser({bool notify = true}) async {
    if (!isOnline) return false;
    try {
      final data = await services.api.request('GET', ApiPaths.myProfile);
      if (data is! Map) return false;
      final freshUser = Map<String, dynamic>.from(data);
      user = AppUser.fromJson(freshUser);
      await services.local.cache('user', freshUser);
      if (notify) notifyListeners();
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<String?> updateProfile(Json body) async {
    try {
      await services.api.request('PATCH', ApiPaths.myProfile, body: body);
      await refreshUser();
      return null;
    } catch (error) {
      return '$error';
    }
  }

  Future<String?> uploadProfilePicture(
    String filePath,
    String fileName,
  ) async {
    try {
      await services.api.upload(
        ApiPaths.profilePicture,
        filePath,
        fileName,
      );
      await refreshUser();
      return null;
    } catch (error) {
      return '$error';
    }
  }

  Future<String?> uploadAttachment({
    required String filePath,
    required String fileName,
    required String entityType,
    required String entityId,
    required String kind,
  }) async {
    try {
      await services.api.upload(
        ApiPaths.attachmentUpload,
        filePath,
        fileName,
        fields: {
          'entityType': entityType,
          'entityId': entityId,
          'kind': kind,
        },
      );
      return null;
    } catch (error) {
      return '$error';
    }
  }

  Future<dynamic> submitMultipart({
    required String method,
    required String path,
    required String filePath,
    required String fileName,
    required Map<String, dynamic> fields,
    String fieldName = 'file',
  }) async {
    if (!isOnline) {
      throw const ApiException(
        'ছবিসহ তথ্য submit করতে internet connection প্রয়োজন।',
      );
    }
    final requestId = DateTime.now().microsecondsSinceEpoch.toString();
    return services.api.upload(
      path,
      filePath,
      fileName,
      method: method,
      fields: fields,
      fieldName: fieldName,
      headers: {'Idempotency-Key': requestId},
    );
  }

  Future<dynamic> submitMultipartFiles({
    required String method,
    required String path,
    required Map<String, String> filePaths,
    required Map<String, String> fileNames,
    required Map<String, dynamic> fields,
  }) async {
    if (!isOnline) {
      throw const ApiException(
        'ছবিসহ তথ্য submit করতে internet connection প্রয়োজন।',
      );
    }
    final requestId = DateTime.now().microsecondsSinceEpoch.toString();
    return services.api.uploadMultiple(
      path,
      method: method,
      filePaths: filePaths,
      fileNames: fileNames,
      fields: fields,
      headers: {'Idempotency-Key': requestId},
    );
  }

  void navigate(int index) {
    navigationIndex = index;
    notifyListeners();
  }

  void selectGarage(String? garageId, {bool openDashboard = false}) {
    selectedGarageId = garageId;
    if (openDashboard) navigationIndex = 0;
    notifyListeners();
  }

  void toggleTheme() {
    darkMode = !darkMode;
    notifyListeners();
  }

  Future<dynamic> cachedGet(String cacheKey, String path,
      {Map<String, dynamic>? query}) async {
    if (isOnline) {
      try {
        final value = await services.api.request('GET', path, query: query);
        await services.local.cache(cacheKey, value);
        return value;
      } catch (_) {
        // Cached content remains useful during server/network interruptions.
      }
    }
    return services.local.readJson(cacheKey) ?? services.local.readList(cacheKey);
  }

  Future<bool> mutate(String method, String path, Json body) async {
    final requestId = DateTime.now().microsecondsSinceEpoch.toString();
    if (isOnline) {
      try {
        await services.api.request(
          method,
          path,
          body: body,
          headers: {'Idempotency-Key': requestId},
        );
        return true;
      } catch (error) {
        if (error is ApiException && (error.statusCode ?? 500) < 500) rethrow;
      }
    }
    await services.local.addToQueue(
      method,
      path,
      body,
      requestId: requestId,
    );
    notifyListeners();
    return false;
  }

  Future<void> syncPending() async {
    if (!isOnline || isSyncing || services.local.queue.isEmpty) return;
    isSyncing = true;
    notifyListeners();
    final remaining = <PendingRequest>[];
    for (final request in services.local.queue) {
      try {
        await services.api.request(
          request.method,
          request.path,
          body: request.body,
          headers: {'Idempotency-Key': request.id},
        );
      } catch (_) {
        remaining.add(request);
      }
    }
    await services.local.saveQueue(remaining);
    isSyncing = false;
    notifyListeners();
  }

  @override
  void dispose() {
    _connectivitySubscription?.cancel();
    super.dispose();
  }
}
