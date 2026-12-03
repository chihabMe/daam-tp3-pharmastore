class User {
  final int id;
  final String name;
  final String email;
  final String role; // 'pharmacist' or 'client'
  final String token;
  final String address;
  final double? latitude;
  final double? longitude;
  final String? avatarUrl;

  const User({
    required this.id,
    required this.name,
    required this.email,
    required this.role,
    required this.token,
    this.address = '',
    this.latitude,
    this.longitude,
    this.avatarUrl,
  });

  bool get isPharmacist => role.toLowerCase() == 'pharmacist';
  bool get isClient => role.toLowerCase() == 'client';
  bool get hasGeoLocation => latitude != null && longitude != null;

  factory User.fromJson(Map<String, dynamic> json) {
    return User(
      id: json['id'] is int
          ? json['id'] as int
          : int.tryParse(json['id']?.toString() ?? '0') ?? 0,
      name: json['name']?.toString() ?? '',
      email: json['email']?.toString() ?? '',
      role: json['role']?.toString().toLowerCase() ?? 'client',
      token: json['token']?.toString() ?? '',
      address: json['address']?.toString() ?? '',
      latitude: json['latitude'] is num
          ? (json['latitude'] as num).toDouble()
          : double.tryParse(json['latitude']?.toString() ?? ''),
      longitude: json['longitude'] is num
          ? (json['longitude'] as num).toDouble()
          : double.tryParse(json['longitude']?.toString() ?? ''),
      avatarUrl: json['avatar_url']?.toString(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'email': email,
      'role': role,
      'token': token,
      'address': address,
      'latitude': latitude,
      'longitude': longitude,
      'avatar_url': avatarUrl,
    };
  }

  User copyWith({
    int? id,
    String? name,
    String? email,
    String? role,
    String? token,
    String? address,
    double? latitude,
    double? longitude,
    String? avatarUrl,
    bool clearAvatar = false,
  }) {
    return User(
      id: id ?? this.id,
      name: name ?? this.name,
      email: email ?? this.email,
      role: role ?? this.role,
      token: token ?? this.token,
      address: address ?? this.address,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      avatarUrl: clearAvatar ? null : (avatarUrl ?? this.avatarUrl),
    );
  }

  @override
  String toString() => 'User(id: $id, name: $name, email: $email, role: $role)';
}
