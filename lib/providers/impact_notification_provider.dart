import 'package:flutter/foundation.dart';

import '../core/api_client.dart';
import '../core/api_config.dart';

class ImpactNotificationProvider extends ChangeNotifier {
  ImpactNotificationProvider(this._api);
  final ApiClient _api;
  Map<String, dynamic> impact = {};
  List<Map<String, dynamic>> notifications = [];
  bool isLoading = false;
  String? errorMessage;

  Future<void> refresh() async {
    isLoading = true;
    errorMessage = null;
    notifyListeners();
    try {
      final results = await Future.wait([
        _api.dio.get<dynamic>(ApiRoutes.impactSummary),
        _api.dio.get<dynamic>(ApiRoutes.notifications),
      ]);
      final summary = results[0].data;
      impact = summary is Map<String, dynamic> ? summary : {};
      final raw = results[1].data;
      final rows = raw is List
          ? raw
          : (raw is Map ? raw['items'] as List? ?? [] : []);
      notifications = rows.whereType<Map<String, dynamic>>().toList();
    } catch (error) {
      errorMessage = _api.messageFor(error);
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }
}
