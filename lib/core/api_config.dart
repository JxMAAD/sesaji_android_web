import 'package:flutter/foundation.dart';

class ApiConfig {
  ApiConfig._();

  static const _configuredBaseUrl = String.fromEnvironment(
    'SESAJI_API_URL',
    defaultValue: 'https://api-sesaji.titiknol.site/api/v1',
  );
  static const androidApkUrl = String.fromEnvironment('SESAJI_ANDROID_APK_URL');

  static String get baseUrl => _configuredBaseUrl;
  static const connectTimeout = Duration(seconds: 15);
  static const receiveTimeout = Duration(seconds: 25);
  static const appName = 'SESAJI';

  static String get platformName => kIsWeb ? 'web' : 'android';
}

class ApiRoutes {
  ApiRoutes._();

  static const authLogin = '/auth/login';
  static const authRegister = '/auth/register';
  static const foodListings = '/food-listings';
  static const foodCategories = '/food-categories';
  static const foodTags = '/food-tags';
  static const foodRequests = '/food-requests';
  static const verifications = '/verifications';
  static const foodReports = '/food-reports';
  static const deliveryTasks = '/delivery-tasks';
  static const volunteerProfileMe = '/volunteer-profiles/me';
  static const impactSummary = '/impact/summary';
  static const notifications = '/notifications';
  static const adminStatistics = '/admin/statistics';
  static const adminVerifications = '/admin/verifications';
  static const adminFoodListings = '/admin/food-listings';
  static const adminFoodReports = '/admin/food-reports';

  static String request(String id) => '$foodRequests/$id';
  static String confirmReceived(String id) => '${request(id)}/confirm-received';
  static String confirmHandover(String id) => '${request(id)}/confirm-handover';
  static String task(String id) => '$deliveryTasks/$id';
  static String claimTask(String id) => '${task(id)}/claim';
  static String verification(String id) => '$adminVerifications/$id';
  static String adminListing(String id) => '$adminFoodListings/$id';
  static String adminUserStatus(String id) => '/admin/users/$id/status';
  static String adminReport(String id) => '$adminFoodReports/$id';
}
