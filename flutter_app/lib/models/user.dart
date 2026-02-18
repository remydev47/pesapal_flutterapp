class UserModel {
  final String id;
  final String email;
  final String? phone;
  final bool isVerified;

  UserModel({
    required this.id,
    required this.email,
    this.phone,
    this.isVerified = false,
  });

  factory UserModel.fromJson(Map<String, dynamic> json) {
    return UserModel(
      id: json['id'] as String,
      email: json['email'] as String,
      phone: json['phone'] as String?,
      isVerified: json['is_verified'] as bool? ?? false,
    );
  }
}
