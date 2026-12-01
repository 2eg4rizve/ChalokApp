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

  static String assetUrl(String? value) {
    if (value == null || value.trim().isEmpty) return '';
    final normalized = value.replaceAll('\\', '/');
    if (normalized.startsWith('http://') || normalized.startsWith('https://')) {
      return normalized;
    }
    return baseUrl + (normalized.startsWith('/') ? normalized : '/$normalized');
  }
}

abstract final class ApiPaths {
  static const signIn = '/api/auth/sign-in/email';
  static const signOut = '/api/auth/sign-out';
  static const session = '/api/auth/get-session';
  static const requestPasswordReset = '/api/auth/request-password-reset';
  static const resetPassword = '/api/auth/reset-password';
  static const register = '/user/api/v1/register';
  static const adminDashboard = '/dashboard/api/v1/admin-dashboard';
  static String garageDashboard(String garageId) =>
      '/dashboard/api/v1/garage-dashboard/$garageId';
  static const bootstrap = '/user/api/v1/bootstrap';
  static const myProfile = '/user/api/v1/me';
  static const profilePicture = '/user/api/v1/profile-pic';
  static const garages = '/garage/api/v1';
  static const myGarages = '/garage/api/v1/mine';
  static String reviewGarage(String garageId) =>
      '/garage/api/v1/$garageId/review';
  static String garageStatus(String garageId) =>
      '/garage/api/v1/$garageId/status';
  static const attachments = '/attachment/api/v1';
  static const attachmentUpload = '/attachment/api/v1/upload';
  static String entityAttachments(String entityType, String entityId) =>
      '/attachment/api/v1/entity/$entityType/$entityId';
  static String attachment(String attachmentId) =>
      '/attachment/api/v1/$attachmentId';
  static const movements = '/in-out/api/v1/all-movements';
  static const garageMovements = '/in-out/api/v1/garage';
  static const gateOut = '/in-out/api/v1/gate-out';
  static const gateIn = '/in-out/api/v1/gate-in';
  static const drivers = '/driver/api/v1/all-drivers';
  static String driver(String driverId) => '/driver/api/v1/$driverId';
  static const addDriver = '/driver/api/v1/add-driver';
  static String updateDriver(String driverId) =>
      '/driver/api/v1/update-driver/$driverId';
  static const garageDrivers = '/driver/api/v1/garage-drivers';
  static const vehicles = '/vehicle/api/v1/all-vehicle-types';
  static String vehicle(String vehicleId) => '/vehicle/api/v1/$vehicleId';
  static const addVehicle = '/vehicle/api/v1/add-vehicle-type';
  static String updateVehicle(String vehicleId) =>
      '/vehicle/api/v1/update-vehicle-type/$vehicleId';
  static const notifications = '/notification/api/v1/my-notifications';
  static const markAllRead = '/notification/api/v1/mark-all-read';

}

