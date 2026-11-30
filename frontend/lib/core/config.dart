import 'package:flutter/foundation.dart';

abstract final class AppConfig {
  static const apiUrl = String.fromEnvironment('API_URL');
  static const configuredClientOrigin = String.fromEnvironment('CLIENT_ORIGIN');

  static String get clientOrigin => configuredClientOrigin.isNotEmpty
      ? configuredClientOrigin
      : 'http://localhost:4000';

  static String get baseUrl {
    if (apiUrl.isNotEmpty) return apiUrl;
    if (kIsWeb) return 'http://localhost:5000';
    return defaultTargetPlatform == TargetPlatform.android
        ? 'http://10.0.2.2:5000'
        : 'http://localhost:5000';
  }
}

abstract final class ApiPaths {
  static const signIn = '/api/auth/sign-in/email';
  static const signOut = '/api/auth/sign-out';
  static const session = '/api/auth/get-session';
  static const register = '/user/api/v1/register';
  static const adminDashboard = '/dashboard/api/v1/admin-dashboard';
  static String garageDashboard(String garageId) =>
      '/dashboard/api/v1/garage-dashboard/$garageId';
  static const bootstrap = '/user/api/v1/bootstrap';
  static const myProfile = '/user/api/v1/me';
  static const garages = '/garage/api/v1';
  static const myGarages = '/garage/api/v1/mine';
  static String reviewGarage(String garageId) =>
      '/garage/api/v1/$garageId/review';
  static const attachments = '/attachment/api/v1';
  static const movements = '/in-out/api/v1/all-movements';
  static const garageMovements = '/in-out/api/v1/garage';
  static const gateOut = '/in-out/api/v1/gate-out';
  static const gateIn = '/in-out/api/v1/gate-in';
  static const drivers = '/driver/api/v1/all-drivers';
  static const garageDrivers = '/driver/api/v1/garage-drivers';
  static const vehicles = '/vehicle/api/v1/all-vehicle-types';
  static const notifications = '/notification/api/v1/my-notifications';
  static const markAllRead = '/notification/api/v1/mark-all-read';
}

