import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';
import '../providers/auth_provider.dart';
import '../providers/project_provider.dart';
import '../utils/constants.dart';

/// Create Project Page - Yeni proje oluşturma sayfası
class CreateProjectPage extends StatefulWidget {
  const CreateProjectPage({super.key});

  @override
  State<CreateProjectPage> createState() => _CreateProjectPageState();
}

class _CreateProjectPageState extends State<CreateProjectPage> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  String? _selectedBathroomType;

  final List<String> _bathroomTypes = [
    'Ana Banyo',
    'Misafir Banyosu',
    'Yatak Odası Banyosu',
    'Diğer',
  ];

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _createProject() async {
    if (_formKey.currentState!.validate()) {
      final authProvider = context.read<AuthProvider>();
      final projectProvider = context.read<ProjectProvider>();

      if (authProvider.user == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Lütfen giriş yapın'),
            backgroundColor: Colors.red,
          ),
        );
        return;
      }

      final project = await projectProvider.createProject(
        userId: authProvider.user!.id,
        name: _nameController.text.trim(),
        bathroomType: _selectedBathroomType,
      );

      if (!mounted) return;

      if (project != null) {
        context.go('${AppConstants.routeProjectDetail}/${project.id}');
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              projectProvider.errorMessage ?? 'Proje oluşturulamadı',
            ),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Yeni Proje'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Başlık
              const Text(
                'Yeni Banyo Projesi',
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Projenize bir isim verin ve başlayın',
                style: TextStyle(
                  fontSize: 16,
                  color: Colors.grey.shade600,
                ),
              ),
              const SizedBox(height: 32),

              // Proje adı
              TextFormField(
                controller: _nameController,
                decoration: const InputDecoration(
                  labelText: 'Proje Adı',
                  hintText: 'Örn: Ana Banyo Yenileme',
                  prefixIcon: Icon(Icons.title_outlined),
                ),
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Lütfen proje adını girin';
                  }
                  if (value.length < 3) {
                    return 'Proje adı en az 3 karakter olmalıdır';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 24),

              // Banyo türü seçimi (opsiyonel)
              const Text(
                'Banyo Türü (Opsiyonel)',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: _bathroomTypes.map((type) {
                  final isSelected = _selectedBathroomType == type;
                  return FilterChip(
                    label: Text(type),
                    selected: isSelected,
                    onSelected: (selected) {
                      setState(() {
                        _selectedBathroomType = selected ? type : null;
                      });
                    },
                  );
                }).toList(),
              ),
              const SizedBox(height: 32),

              // Oluştur butonu
              Consumer<ProjectProvider>(
                builder: (context, projectProvider, _) {
                  return SizedBox(
                    height: 56,
                    child: ElevatedButton(
                      onPressed: projectProvider.isLoading ? null : _createProject,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.blue,
                        foregroundColor: Colors.white,
                      ),
                      child: projectProvider.isLoading
                          ? const SizedBox(
                              height: 24,
                              width: 24,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                valueColor: AlwaysStoppedAnimation<Color>(
                                  Colors.white,
                                ),
                              ),
                            )
                          : const Text(
                              'Proje Oluştur',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

