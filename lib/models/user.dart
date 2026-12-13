class User {
  final String id;
  final String name;
  final String campus;
  final String major;
  final String country;
  final List<String> langs;
  final List<String> interests;
  final String bio;
  final String avatarAsset;

  /// Tanpa tanda @. Bila kosong di JSON, dibuat dari nama depan huruf kecil.
  final String username;

  const User({
    required this.id,
    required this.name,
    required this.campus,
    required this.major,
    required this.country,
    required this.langs,
    required this.interests,
    required this.bio,
    required this.avatarAsset,
    required this.username,
  });

  factory User.fromJson(Map<String, dynamic> j) {
    final id = j['id'] as String;
    final name = j['name'] as String;
    final rawUsername = ((j['username'] ?? '') as String).trim();
    return User(
      id: id,
      name: name,
      campus: (j['campus'] ?? '') as String,
      major: (j['major'] ?? '') as String,
      country: (j['country'] ?? '') as String,
      langs: List<String>.from((j['langs'] ?? const []) as List),
      interests: List<String>.from((j['interests'] ?? const []) as List),
      bio: (j['bio'] ?? '') as String,
      avatarAsset: (j['avatarAsset'] ?? '') as String,
      username: rawUsername.isNotEmpty
          ? rawUsername
          : defaultUsername(name, fallback: id),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'campus': campus,
        'major': major,
        'country': country,
        'langs': langs,
        'interests': interests,
        'bio': bio,
        'avatarAsset': avatarAsset,
        'username': username,
      };

  /// Huruf awal dari dua kata pertama nama, huruf besar (mis. "SW").
  String get initials {
    final parts =
        name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    if (parts.isEmpty) return '?';
    final letters = parts.take(2).map((p) => p.substring(0, 1)).join();
    return letters.toUpperCase();
  }

  /// Nama depan, huruf kecil, hanya a-z 0-9 _ . ; bila hasilnya kosong
  /// (mis. nama non-Latin) dipakai [fallback].
  static String defaultUsername(String name, {String fallback = 'user'}) {
    final parts = name.trim().split(RegExp(r'\s+'));
    final first = parts.isEmpty ? '' : parts.first;
    final cleaned = first.toLowerCase().replaceAll(RegExp(r'[^a-z0-9_.]'), '');
    return cleaned.isEmpty ? fallback : cleaned;
  }

  User copyWith({
    String? name,
    String? username,
    String? major,
    String? bio,
    List<String>? interests,
  }) =>
      User(
        id: id,
        name: name ?? this.name,
        campus: campus,
        major: major ?? this.major,
        country: country,
        langs: langs,
        interests: interests ?? this.interests,
        bio: bio ?? this.bio,
        avatarAsset: avatarAsset,
        username: username ?? this.username,
      );
}
