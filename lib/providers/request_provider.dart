import 'package:flutter/foundation.dart';

import '../core/api_client.dart';
import '../core/api_config.dart';

class RequestProvider extends ChangeNotifier {
  RequestProvider(this._api);
  final ApiClient _api;
  List<Map<String, dynamic>> requests = [];
  bool isLoading = false;
  String? errorMessage;

  Future<void> fetchRequests() async {
    isLoading = true;
    errorMessage = null;
    notifyListeners();
    try {
      final response = await _api.dio.get<dynamic>(ApiRoutes.foodRequests);
      final value = response.data;
      final rows = value is List
          ? value
          : (value is Map ? value['items'] as List? ?? [] : []);
      requests = rows.whereType<Map<String, dynamic>>().toList();
    } catch (error) {
      errorMessage = _api.messageFor(error);
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  Future<void> createRequest({
    required String listingId,
    required int quantity,
    required String fulfillmentMethod,
  }) async {
    await _api.dio.post<void>(
      ApiRoutes.foodRequests,
      data: {
        'listing_id': listingId,
        'quantity_portions': quantity,
        'fulfillment_method': fulfillmentMethod,
      },
    );
    await fetchRequests();
  }

  Future<void> respond({
    required String requestId,
    required bool approve,
    DateTime? scheduledStart,
    DateTime? scheduledEnd,
    String? rejectionReason,
  }) async {
    await _api.dio.patch<void>(
      ApiRoutes.request(requestId),
      data: {
        'status': approve ? 'APPROVED' : 'REJECTED',
        if (approve && scheduledStart != null)
          'scheduled_start': scheduledStart.toUtc().toIso8601String(),
        if (approve && scheduledEnd != null)
          'scheduled_end': scheduledEnd.toUtc().toIso8601String(),
        if (!approve) 'rejection_reason': rejectionReason,
      },
    );
    await fetchRequests();
  }

  Future<void> confirmReceived(String requestId) async {
    await _api.dio.post<void>(ApiRoutes.confirmReceived(requestId));
    await fetchRequests();
  }

  Future<void> confirmHandover(String requestId) async {
    await _api.dio.post<void>(ApiRoutes.confirmHandover(requestId));
    await fetchRequests();
  }
}
