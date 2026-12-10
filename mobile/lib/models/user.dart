class User {
  final int id;
  final String name;
  final String username;
  final String role;
  final String? avatarPath;

  const User({
    required this.id,
    required this.name,
    required this.username,
    required this.role,
    this.avatarPath,
  });

  bool get isAdmin => role == 'admin';
  bool get isMahasiswa => role == 'mahasiswa';

  String get initials {
    final parts = name.trim().split(RegExp(r'\s+')).where((e) => e.isNotEmpty).toList();
    if (parts.isEmpty) return 'FK';
    if (parts.length == 1) return parts.first.substring(0, 1).toUpperCase();
    return '${parts.first[0]}${parts[1][0]}'.toUpperCase();
  }

  factory User.fromJson(Map<String, dynamic> json) {
    return User(
      id: _asInt(json['id']),
      name: (json['name'] ?? '').toString(),
      username: (json['username'] ?? '').toString(),
      role: (json['role'] ?? 'mahasiswa').toString(),
      avatarPath: json['avatar_path']?.toString(),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'username': username,
        'role': role,
        'avatar_path': avatarPath,
      };
}

int _asInt(dynamic value) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  return int.tryParse(value?.toString() ?? '') ?? 0;
}
