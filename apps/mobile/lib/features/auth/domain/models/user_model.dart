class UserModel {
  final String id;
  final String phone;
  final String? name;
  final String? businessName;
  final String role;

  const UserModel({
    required this.id,
    required this.phone,
    this.name,
    this.businessName,
    required this.role,
  });

  factory UserModel.fromJson(Map<String, dynamic> json) {
    return UserModel(
      id: json['id'] as String? ?? json['_id'] as String? ?? '',
      phone: json['phone'] as String? ?? '',
      name: json['name'] as String?,
      businessName: json['businessName'] as String?,
      role: json['role'] as String? ?? 'merchant',
    );
  }

  bool get isAuthenticated => id.isNotEmpty;
}

class AuthStateModel {
  final UserModel? user;
  final bool isLoading;
  final String? error;

  const AuthStateModel({
    this.user,
    this.isLoading = false,
    this.error,
  });

  bool get isAuthenticated => user?.isAuthenticated ?? false;

  AuthStateModel copyWith({
    UserModel? user,
    bool? isLoading,
    String? error,
  }) {
    return AuthStateModel(
      user: user ?? this.user,
      isLoading: isLoading ?? this.isLoading,
      error: error,
    );
  }
}
