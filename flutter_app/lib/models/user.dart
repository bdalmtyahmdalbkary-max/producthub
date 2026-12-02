import 'dart:convert';

/// Plain Dart model for the authenticated user returned by GET /api/user.
class User {
  const User({
    required this.id,
    required this.name,
    required this.email,
    this.memberSince,
    this.favoritesCount = 0,
  });

  final int id;
  final String name;
  final String email;
  final String? memberSince;
  final int favoritesCount;

  /// Builds a User from the JSON map decoded from the API response.
  factory User.fromJson(Map<String, dynamic> json) {
    return User(
      id: (json['id'] as num).toInt(),
      name: json['name'] as String? ?? '',
      email: json['email'] as String? ?? '',
      memberSince: json['member_since'] as String?,
      favoritesCount: (json['favorites_count'] as num?)?.toInt() ?? 0,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'email': email,
        'member_since': memberSince,
        'favorites_count': favoritesCount,
      };

  /// Initials used by the profile avatar, e.g. "Sara Ali" -> "SA".
  String get initials {
    final parts = name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    if (parts.isEmpty) return '?';
    if (parts.length == 1) return parts.first.substring(0, 1).toUpperCase();
    return (parts.first.substring(0, 1) + parts.last.substring(0, 1)).toUpperCase();
  }

  String get encoded => jsonEncode(toJson());
}