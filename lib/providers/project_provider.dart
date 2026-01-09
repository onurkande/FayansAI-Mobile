import 'package:flutter/foundation.dart';
import '../models/project.dart';
import '../services/project_service.dart';

/// Project state management
/// Proje listesi ve seçili proje durumunu yönetir
class ProjectProvider with ChangeNotifier {
  final ProjectService _projectService = ProjectService();

  List<Project> _projects = [];
  Project? _selectedProject;
  bool _isLoading = false;
  String? _errorMessage;

  List<Project> get projects => _projects;
  Project? get selectedProject => _selectedProject;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  /// Kullanıcının projelerini yükle
  Future<void> loadProjects(String userId) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _projects = await _projectService.getUserProjects(userId);
      _isLoading = false;
      notifyListeners();
    } catch (e) {
      _errorMessage = e.toString();
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Yeni proje oluştur
  Future<Project?> createProject({
    required String userId,
    required String name,
    String? bathroomType,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final project = await _projectService.createProject(
        userId: userId,
        name: name,
        bathroomType: bathroomType,
      );
      _projects.insert(0, project); // En üste ekle
      _isLoading = false;
      notifyListeners();
      return project;
    } catch (e) {
      _errorMessage = e.toString();
      _isLoading = false;
      notifyListeners();
      return null;
    }
  }

  /// Proje detayını yükle
  Future<void> loadProject(String projectId) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _selectedProject = await _projectService.getProject(projectId);
      if (_selectedProject != null) {
        // Listede de güncelle
        final index = _projects.indexWhere((p) => p.id == projectId);
        if (index != -1) {
          _projects[index] = _selectedProject!;
        }
      }
      _isLoading = false;
      notifyListeners();
    } catch (e) {
      _errorMessage = e.toString();
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Proje güncelle
  Future<bool> updateProject(Project project) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final updatedProject = await _projectService.updateProject(project);
      
      // Listede güncelle
      final index = _projects.indexWhere((p) => p.id == project.id);
      if (index != -1) {
        _projects[index] = updatedProject;
      }

      // Seçili projeyi güncelle
      if (_selectedProject?.id == project.id) {
        _selectedProject = updatedProject;
      }

      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = e.toString();
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  /// Proje sil
  Future<bool> deleteProject(String projectId) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await _projectService.deleteProject(projectId);
      _projects.removeWhere((p) => p.id == projectId);
      
      if (_selectedProject?.id == projectId) {
        _selectedProject = null;
      }

      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = e.toString();
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  /// Seçili projeyi ayarla
  void setSelectedProject(Project? project) {
    _selectedProject = project;
    notifyListeners();
  }

  /// Hata mesajını temizle
  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }
}

