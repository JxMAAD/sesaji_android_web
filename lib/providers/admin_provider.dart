import 'package:flutter/foundation.dart';

import '../core/api_client.dart';
import '../core/api_config.dart';

class AdminProvider extends ChangeNotifier {
  AdminProvider(this._api);
  final ApiClient _api;
  Map<String, dynamic> statistics = {};
  List<Map<String, dynamic>> verifications = [];
  List<Map<String, dynamic>> listings = [];
  List<Map<String, dynamic>> reports = [];
  bool isLoading = false;
  String? errorMessage;

  Future<void> refresh() async {
    isLoading = true;
    errorMessage = null;
    notifyListeners();
    try {
      final responses = await Future.wait([
        _api.dio.get<dynamic>(ApiRoutes.adminStatistics),
        _api.dio.get<dynamic>(
          ApiRoutes.adminVerifications,
          queryParameters: {'status': 'PENDING'},
        ),
        _api.dio.get<dynamic>(
          ApiRoutes.adminFoodListings,
          queryParameters: {'status': 'ACTIVE'},
        ),
        _api.dio.get<dynamic>(
          ApiRoutes.adminFoodReports,
          queryParameters: {'status': 'PENDING'},
        ),
      ]);
      statistics = responses[0].data is Map<String, dynamic>
          ? responses[0].data as Map<String, dynamic>
          : {};
      verifications = _items(responses[1].data);
      listings = _items(responses[2].data);
      reports = _items(responses[3].data);
    } catch (error) {
      errorMessage = _api.messageFor(error);
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  List<Map<String, dynamic>> _items(dynamic value) {
    final rows = value is List
        ? value
        : (value is Map ? value['items'] as List? ?? [] : []);
    return rows.whereType<Map<String, dynamic>>().toList();
  }

  Future<void> reviewVerification(
    String id, {
    required bool approve,
    String? reason,
  }) async {
    await _api.dio.patch<void>(
      ApiRoutes.verification(id),
      data: {
        'status': approve ? 'VERIFIED' : 'REJECTED',
        if (!approve) 'rejection_reason': reason,
      },
    );
    await refresh();
  }

  Future<void> removeListing(String id) async {
    await _api.dio.patch<void>(
      ApiRoutes.adminListing(id),
      data: {'status': 'REMOVED'},
    );
    await refresh();
  }

  Future<void> suspendUser(String id, String notes) async {
    await _api.dio.patch<void>(
      ApiRoutes.adminUserStatus(id),
      data: {'account_status': 'SUSPENDED', 'resolution_notes': notes},
    );
    await refresh();
  }

  Future<void> resolveReport(String id, String notes) async {
    await _api.dio.patch<void>(
      ApiRoutes.adminReport(id),
      data: {'status': 'RESOLVED', 'resolution_notes': notes},
    );
    await refresh();
  }
}
