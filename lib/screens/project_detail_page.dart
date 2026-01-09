import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';
import '../providers/project_provider.dart';
import '../models/project.dart';
import '../utils/constants.dart';

/// Project Detail Page - Proje detay sayfası
/// Adım göstergesi ve her adıma yönlendirme
class ProjectDetailPage extends StatefulWidget {
  final String projectId;

  const ProjectDetailPage({
    super.key,
    required this.projectId,
  });

  @override
  State<ProjectDetailPage> createState() => _ProjectDetailPageState();
}

class _ProjectDetailPageState extends State<ProjectDetailPage> {
  @override
  void initState() {
    super.initState();
    _loadProject();
  }

  Future<void> _loadProject() async {
    final projectProvider = context.read<ProjectProvider>();
    await projectProvider.loadProject(widget.projectId);
  }

  List<ProjectStep> _getSteps(ProjectStatus status) {
    return [
      ProjectStep(
        title: 'Tarama',
        description: 'Banyonuzu tarayın',
        icon: Icons.camera_alt_outlined,
        route: '${AppConstants.routeScan}/${widget.projectId}',
        isCompleted: status.index >= ProjectStatus.scanned.index,
        isActive: status == ProjectStatus.created || status == ProjectStatus.scanned,
      ),
      ProjectStep(
        title: 'Yerleşim',
        description: 'Elemanları yerleştirin',
        icon: Icons.architecture_outlined,
        route: '${AppConstants.routeLayoutEditor}/${widget.projectId}',
        isCompleted: status.index >= ProjectStatus.layoutDone.index,
        isActive: status == ProjectStatus.scanned || status == ProjectStatus.layoutDone,
      ),
      ProjectStep(
        title: 'Stil & Prompt',
        description: 'Tasarım stilini seçin',
        icon: Icons.auto_awesome_outlined,
        route: '${AppConstants.routeStyleSelection}/${widget.projectId}',
        isCompleted: status.index >= ProjectStatus.promptDone.index,
        isActive: status == ProjectStatus.layoutDone || status == ProjectStatus.promptDone,
      ),
      ProjectStep(
        title: 'Render',
        description: 'Tasarımı oluşturun',
        icon: Icons.image_outlined,
        route: '${AppConstants.routeRenderLoading}/${widget.projectId}',
        isCompleted: status == ProjectStatus.completed,
        isActive: status == ProjectStatus.promptDone || status == ProjectStatus.rendering || status == ProjectStatus.completed,
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Proje Detayı'),
        actions: [
          IconButton(
            icon: const Icon(Icons.more_vert),
            onPressed: () {
              // Proje ayarları menüsü (ileride eklenecek)
            },
          ),
        ],
      ),
      body: Consumer<ProjectProvider>(
        builder: (context, projectProvider, _) {
          if (projectProvider.isLoading && projectProvider.selectedProject == null) {
            return const Center(child: CircularProgressIndicator());
          }

          final project = projectProvider.selectedProject;
          if (project == null) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.error_outline, size: 64, color: Colors.grey),
                  const SizedBox(height: 16),
                  const Text('Proje bulunamadı'),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: () => context.go(AppConstants.routeHome),
                    child: const Text('Ana Sayfaya Dön'),
                  ),
                ],
              ),
            );
          }

          final steps = _getSteps(project.status);

          return SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Proje bilgileri
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          project.name,
                          style: const TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        if (project.bathroomType != null) ...[
                          const SizedBox(height: 8),
                          Text(
                            project.bathroomType!,
                            style: TextStyle(
                              fontSize: 16,
                              color: Colors.grey.shade600,
                            ),
                          ),
                        ],
                        const SizedBox(height: 16),
                        Row(
                          children: [
                            Icon(Icons.calendar_today_outlined,
                                size: 16, color: Colors.grey.shade600),
                            const SizedBox(width: 8),
                            Text(
                              'Oluşturulma: ${_formatDate(project.createdAt)}',
                              style: TextStyle(
                                fontSize: 14,
                                color: Colors.grey.shade600,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 32),

                // Adımlar
                const Text(
                  'Proje Adımları',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 16),
                ...steps.map((step) => _buildStepCard(context, step)),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildStepCard(BuildContext context, ProjectStep step) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: InkWell(
        onTap: step.isActive
            ? () => context.push(step.route)
            : null,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              // Durum ikonu
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: step.isCompleted
                      ? Colors.green.withOpacity(0.1)
                      : step.isActive
                          ? Colors.blue.withOpacity(0.1)
                          : Colors.grey.withOpacity(0.1),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  step.isCompleted
                      ? Icons.check_circle
                      : step.isActive
                          ? step.icon
                          : Icons.lock_outlined,
                  color: step.isCompleted
                      ? Colors.green
                      : step.isActive
                          ? Colors.blue
                          : Colors.grey,
                ),
              ),
              const SizedBox(width: 16),
              // Adım bilgileri
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      step.title,
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: step.isActive ? Colors.black : Colors.grey,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      step.description,
                      style: TextStyle(
                        fontSize: 14,
                        color: Colors.grey.shade600,
                      ),
                    ),
                  ],
                ),
              ),
              // Ok ikonu
              if (step.isActive)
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
    return '${date.day}/${date.month}/${date.year}';
  }
}

class ProjectStep {
  final String title;
  final String description;
  final IconData icon;
  final String route;
  final bool isCompleted;
  final bool isActive;

  ProjectStep({
    required this.title,
    required this.description,
    required this.icon,
    required this.route,
    required this.isCompleted,
    required this.isActive,
  });
}

