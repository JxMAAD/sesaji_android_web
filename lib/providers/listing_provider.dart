import 'package:flutter/foundation.dart';

import '../core/api_client.dart';
import '../core/api_config.dart';
import '../models/food_listing.dart';

class ListingProvider extends ChangeNotifier {
  ListingProvider(this._api);
  final ApiClient _api;
  List<FoodListing> listings = [];
  bool isLoading = false;
  String? errorMessage;

  Future<void> fetchListings({String? query, bool ownOnly = false}) async {
    isLoading = true;
    errorMessage = null;
    notifyListeners();
    try {
      final response = await _api.dio.get<dynamic>(
        ApiRoutes.foodListings,
        queryParameters: {
          'status': 'ACTIVE',
          if (query?.isNotEmpty ?? false) 'search': query,
          if (ownOnly) 'own_only': true,
        },
      );
      final data = response.data;
      final rows = data is List
          ? data
          : (data is Map ? data['items'] as List? ?? [] : []);
      listings = rows
          .whereType<Map<String, dynamic>>()
          .map(FoodListing.fromJson)
          .toList();
    } catch (error) {
      errorMessage = _api.messageFor(error);
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }
}
