class FoodListing {
  const FoodListing({
    required this.id,
    required this.name,
    required this.description,
    required this.availablePortions,
    required this.pickupDeadline,
    required this.status,
    this.imageUrl,
    this.categoryName,
    this.address,
  });

  final String id;
  final String name;
  final String description;
  final int availablePortions;
  final DateTime? pickupDeadline;
  final String status;
  final String? imageUrl;
  final String? categoryName;
  final String? address;

  factory FoodListing.fromJson(Map<String, dynamic> json) => FoodListing(
    id: json['id']?.toString() ?? '',
    name: json['name'] as String? ?? 'Donasi makanan',
    description: json['description'] as String? ?? '',
    availablePortions: (json['available_portions'] as num?)?.toInt() ?? 0,
    pickupDeadline: DateTime.tryParse(json['pickup_deadline'] as String? ?? ''),
    status: json['status'] as String? ?? 'ACTIVE',
    imageUrl: json['image_url'] as String?,
    categoryName: json['category_name'] as String?,
    address: json['address'] as String?,
  );
}
