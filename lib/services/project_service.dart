import '../models/project.dart';

/// Mock project service
/// Backend API hazır olduğunda bu servis gerçek API çağrılarıyla değiştirilecek
class ProjectService {
  // Mock proje veritabanı (gerçek uygulamada backend'de olur)
  static final List<Project> _mockProjects = [
    Project(
      id: '1',
      name: 'Ana Banyo Yenileme',
      userId: '1',
      status: ProjectStatus.completed,
      createdAt: DateTime.now().subtract(const Duration(days: 5)),
      updatedAt: DateTime.now().subtract(const Duration(days: 1)),
      bathroomType: 'Ana Banyo',
      thumbnailUrl: null,
    ),
    Project(
      id: '2',
      name: 'Misafir Banyosu',
      userId: '1',
      status: ProjectStatus.layoutDone,
      createdAt: DateTime.now().subtract(const Duration(days: 2)),
      updatedAt: DateTime.now().subtract(const Duration(hours: 5)),
      bathroomType: 'Misafir Banyosu',
      thumbnailUrl: null,
    ),
    Project(
      id: '3',
      name: 'Yeni Proje',
      userId: '1',
      status: ProjectStatus.scanned,
      createdAt: DateTime.now().subtract(const Duration(hours: 12)),
      updatedAt: DateTime.now().subtract(const Duration(hours: 10)),
      bathroomType: null,
      thumbnailUrl: null,
    ),
  ];

  /// Kullanıcının tüm projelerini getir
  Future<List<Project>> getUserProjects(String userId) async {
    // Simüle edilmiş network gecikmesi
    await Future.delayed(const Duration(milliseconds: 500));

    return _mockProjects.where((p) => p.userId == userId).toList()
      ..sort((a, b) => b.updatedAt?.compareTo(a.updatedAt ?? a.createdAt) ?? 
                      b.createdAt.compareTo(a.createdAt));
  }

  /// Proje oluştur
  Future<Project> createProject({
    required String userId,
    required String name,
    String? bathroomType,
  }) async {
    // Simüle edilmiş network gecikmesi
    await Future.delayed(const Duration(milliseconds: 500));

    final newProject = Project(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      name: name,
      userId: userId,
      status: ProjectStatus.created,
      createdAt: DateTime.now(),
      bathroomType: bathroomType,
    );

    _mockProjects.add(newProject);
    return newProject;
  }

  /// Proje detayını getir
  Future<Project?> getProject(String projectId) async {
    await Future.delayed(const Duration(milliseconds: 300));

    try {
      return _mockProjects.firstWhere((p) => p.id == projectId);
    } catch (e) {
      return null;
    }
  }

  /// Proje güncelle
  Future<Project> updateProject(Project project) async {
    await Future.delayed(const Duration(milliseconds: 500));

    final index = _mockProjects.indexWhere((p) => p.id == project.id);
    if (index != -1) {
      _mockProjects[index] = project.copyWith(updatedAt: DateTime.now());
      return _mockProjects[index];
    }

    throw Exception('Proje bulunamadı');
  }

  /// Proje sil
  Future<void> deleteProject(String projectId) async {
    await Future.delayed(const Duration(milliseconds: 300));

    _mockProjects.removeWhere((p) => p.id == projectId);
  }
}

