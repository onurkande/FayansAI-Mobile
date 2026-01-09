import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';
import '../providers/auth_provider.dart';
import '../providers/project_provider.dart';
import '../models/project.dart';
import '../utils/constants.dart';

/// Home Page - Projeler listesi sayfası
class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  @override
  void initState() {
    super.initState();
    _loadProjects();
  }

  Future<void> _loadProjects() async {
    final authProvider = context.read<AuthProvider>();
    if (authProvider.user != null) {
      final projectProvider = context.read<ProjectProvider>();
      await projectProvider.loadProjects(authProvider.user!.id);
    }
  }

  String _getStatusText(ProjectStatus status) {
    switch (status) {
      case ProjectStatus.created:
        return 'Oluşturuldu';
      case ProjectStatus.scanned:
        return 'Tarandı';
      case ProjectStatus.layoutDone:
        return 'Yerleşim Yapıldı';
      case ProjectStatus.promptDone:
        return 'Prompt Hazır';
      case ProjectStatus.rendering:
        return 'Render Alınıyor';
      case ProjectStatus.completed:
        return 'Tamamlandı';
    }
  }

  Color _getStatusColor(ProjectStatus status) {
    switch (status) {
      case ProjectStatus.created:
        return Colors.grey;
      case ProjectStatus.scanned:
        return Colors.blue;
      case ProjectStatus.layoutDone:
        return Colors.orange;
      case ProjectStatus.promptDone:
        return Colors.purple;
      case ProjectStatus.rendering:
        return Colors.amber;
      case ProjectStatus.completed:
        return Colors.green;
    }
  }

  IconData _getStatusIcon(ProjectStatus status) {
    switch (status) {
      case ProjectStatus.created:
        return Icons.add_circle_outline;
      case ProjectStatus.scanned:
        return Icons.camera_alt_outlined;
      case ProjectStatus.layoutDone:
        return Icons.architecture_outlined;
      case ProjectStatus.promptDone:
        return Icons.text_fields_outlined;
      case ProjectStatus.rendering:
        return Icons.hourglass_empty_outlined;
      case ProjectStatus.completed:
        return Icons.check_circle_outline;
    }
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = context.watch<AuthProvider>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Projelerim'),
        actions: [
          IconButton(
            icon: const Icon(Icons.settings_outlined),
            onPressed: () => context.push(AppConstants.routeSettings),
          ),
        ],
      ),
      body: authProvider.user == null
          ? const Center(child: Text('Lütfen giriş yapın'))
          : RefreshIndicator(
              onRefresh: _loadProjects,
              child: Consumer<ProjectProvider>(
                builder: (context, projectProvider, _) {
                  if (projectProvider.isLoading && projectProvider.projects.isEmpty) {
                    return const Center(child: CircularProgressIndicator());
                  }

                  if (projectProvider.projects.isEmpty) {
                    return _buildEmptyState(context);
                  }

                  return ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: projectProvider.projects.length,
                    itemBuilder: (context, index) {
                      final project = projectProvider.projects[index];
                      return _buildProjectCard(context, project);
                    },
                  );
                },
              ),
            ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push(AppConstants.routeCreateProject),
        icon: const Icon(Icons.add),
        label: const Text('Yeni Proje'),
      ),
    );
  }

  Widget _buildEmptyState(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.folder_outlined,
            size: 80,
            color: Colors.grey.shade400,
          ),
          const SizedBox(height: 16),
          Text(
            'Henüz proje yok',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: Colors.grey.shade600,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Yeni bir banyo projesi oluşturmak için\nbutona tıklayın',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 14,
              color: Colors.grey.shade500,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProjectCard(BuildContext context, Project project) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: InkWell(
        onTap: () {
          context.push('${AppConstants.routeProjectDetail}/${project.id}');
        },
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              // Proje ikonu/thumbnail
              Container(
                width: 60,
                height: 60,
                decoration: BoxDecoration(
                  color: _getStatusColor(project.status).withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  _getStatusIcon(project.status),
                  color: _getStatusColor(project.status),
                  size: 30,
                ),
              ),
              const SizedBox(width: 16),
              // Proje bilgileri
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      project.name,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: _getStatusColor(project.status).withOpacity(0.1),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            _getStatusText(project.status),
                            style: TextStyle(
                              fontSize: 12,
                              color: _getStatusColor(project.status),
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                        if (project.bathroomType != null) ...[
                          const SizedBox(width: 8),
                          Text(
                            '• ${project.bathroomType}',
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.grey.shade600,
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      _formatDate(project.updatedAt ?? project.createdAt),
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.grey.shade500,
                      ),
                    ),
                  ],
                ),
              ),
              // Ok ikonu
              Icon(
                Icons.chevron_right,
                color: Colors.grey.shade400,
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _formatDate(DateTime date) {
    final now = DateTime.now();
    final difference = now.difference(date);

    if (difference.inDays == 0) {
      if (difference.inHours == 0) {
        return '${difference.inMinutes} dakika önce';
      }
      return '${difference.inHours} saat önce';
    } else if (difference.inDays == 1) {
      return 'Dün';
    } else if (difference.inDays < 7) {
      return '${difference.inDays} gün önce';
    } else {
      return '${date.day}/${date.month}/${date.year}';
    }
  }
}

