class AppUser {
  const AppUser({
    required this.id,
    required this.fullName,
    required this.email,
    required this.role,
    required this.accountStatus,
    this.phoneNumber,
    this.emailVerifiedAt,
    this.phoneVerifiedAt,
  });

  final String id;
  final String fullName;
  final String email;
  final String role;
  final String accountStatus;
  final String? phoneNumber;
  final String? emailVerifiedAt;
  final String? phoneVerifiedAt;

  bool get isAdmin => role.toUpperCase() == 'ADMIN';
  bool get isVerified => accountStatus.toUpperCase() == 'VERIFIED';
  bool get isIndividualVerified =>
      emailVerifiedAt != null || phoneVerifiedAt != null;

  factory AppUser.fromJson(Map<String, dynamic> json) => AppUser(
    id: json['id']?.toString() ?? '',
    fullName: json['full_name'] as String? ?? 'Pengguna SESAJI',
    email: json['email'] as String? ?? '',
    role: (json['role'] is Map<String, dynamic>)
        ? (json['role']['name'] as String? ?? '')
        : (json['role_name'] as String? ?? json['role'] as String? ?? ''),
    accountStatus: json['account_status'] as String? ?? 'PENDING',
    phoneNumber: json['phone_number'] as String?,
    emailVerifiedAt: json['email_verified_at'] as String?,
    phoneVerifiedAt: json['phone_verified_at'] as String?,
  );
}
