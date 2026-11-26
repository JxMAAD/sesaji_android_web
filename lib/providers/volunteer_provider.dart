import 'package:flutter/foundation.dart';
import 'package:dio/dio.dart';

import '../core/api_client.dart';
import '../core/api_config.dart';

class VolunteerProvider extends ChangeNotifier {
  VolunteerProvider(this._api);
  final ApiClient _api;
  List<Map<String, dynamic>> tasks = [];
  Map<String, dynamic>? currentTask;
  bool isAvailable = false;
  bool isLoading = false;
  String? errorMessage;

  Future<void> fetchTasks() async {
    isLoading = true;
    errorMessage = null;
    notifyListeners();
    try {
      final response = await _api.dio.get<dynamic>(
        ApiRoutes.deliveryTasks,
        queryParameters: {'status': 'OPEN'},
      );
      final value = response.data;
      final rows = value is List
          ? value
          : (value is Map ? value['items'] as List? ?? [] : []);
      tasks = rows.whereType<Map<String, dynamic>>().toList();
    } catch (error) {
      errorMessage = _api.messageFor(error);
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  Future<void> claimTask(String taskId) async {
    await _api.dio.post<void>(ApiRoutes.claimTask(taskId));
    await fetchTask(taskId);
    await fetchTasks();
  }

  Future<void> fetchTask(String taskId) async {
    final response = await _api.dio.get<dynamic>(ApiRoutes.task(taskId));
    final data = response.data;
    if (data is Map<String, dynamic>) {
      currentTask = data['task'] is Map<String, dynamic>
          ? data['task'] as Map<String, dynamic>
          : data;
      notifyListeners();
    }
  }

  Future<void> updateTaskStatus(
    String taskId,
    String status, {
    String? handoverCode,
    Uint8List? evidence,
  }) async {
    final payload = <String, dynamic>{'status': status};
    if (handoverCode != null) payload['handover_code'] = handoverCode;
    if (evidence != null) {
      payload['evidence_image'] = MultipartFile.fromBytes(
        evidence,
        filename: 'bukti-penyerahan.jpg',
      );
    }
    await _api.dio.patch<void>(
      ApiRoutes.task(taskId),
      data: FormData.fromMap(payload),
    );
    await fetchTask(taskId);
    await fetchTasks();
  }

  Future<void> setAvailability(bool available) async {
    await _api.dio.patch<void>(
      ApiRoutes.volunteerProfileMe,
      data: {'is_available': available},
    );
    isAvailable = available;
    notifyListeners();
    if (available) await fetchTasks();
  }
}
