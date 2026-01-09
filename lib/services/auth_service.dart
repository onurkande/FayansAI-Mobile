import '../models/user.dart';

/// Mock authentication service
/// Backend API hazır olduğunda bu servis gerçek API çağrılarıyla değiştirilecek
class AuthService {
  // Mock kullanıcı veritabanı (gerçek uygulamada backend'de olur)
  static final List<Map<String, dynamic>> _mockUsers = [
    {
      'id': '1',
      'email': 'test@example.com',
      'password': '123456', // Gerçek uygulamada hash'lenmiş olur
      'name': 'Test Kullanıcı',
      'created_at': '2024-01-01T00:00:00Z',
    },
  ];

  /// Login işlemi (mock)
  Future<User?> login(String email, String password) async {
    // Simüle edilmiş network gecikmesi
    await Future.delayed(const Duration(seconds: 1));

    // Mock kullanıcı kontrolü
    final user = _mockUsers.firstWhere(
      (u) => u['email'] == email && u['password'] == password,
      orElse: () => {},
    );

    if (user.isEmpty) {
      throw Exception('E-posta veya şifre hatalı');
    }

    return User(
      id: user['id'] as String,
      email: user['email'] as String,
      name: user['name'] as String,
      createdAt: DateTime.parse(user['created_at'] as String),
    );
  }

  /// Register işlemi (mock)
  Future<User> register(String email, String password, String name) async {
    // Simüle edilmiş network gecikmesi
    await Future.delayed(const Duration(seconds: 1));

    // Email kontrolü
    if (_mockUsers.any((u) => u['email'] == email)) {
      throw Exception('Bu e-posta adresi zaten kullanılıyor');
    }

    // Yeni kullanıcı oluştur
    final newUser = {
      'id': DateTime.now().millisecondsSinceEpoch.toString(),
      'email': email,
      'password': password,
      'name': name,
      'created_at': DateTime.now().toIso8601String(),
    };

    _mockUsers.add(newUser);

    return User(
      id: newUser['id'] as String,
      email: newUser['email'] as String,
      name: newUser['name'] as String,
      createdAt: DateTime.parse(newUser['created_at'] as String),
    );
  }

  /// Logout işlemi
  Future<void> logout() async {
    await Future.delayed(const Duration(milliseconds: 500));
    // Gerçek uygulamada token silinir, session temizlenir
  }
}

