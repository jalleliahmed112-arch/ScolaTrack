import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'app_theme.dart';
import 'user.dart';

class DepartmentManagementPage extends StatefulWidget {
  const DepartmentManagementPage({super.key});

  @override
  State<DepartmentManagementPage> createState() => _DepartmentManagementPageState();
}

class _DepartmentManagementPageState extends State<DepartmentManagementPage> {
  List<Department> _departments = [];
  bool _isLoading = true;

  String get _baseUrl {
    if (kIsWeb) return 'http://localhost:8080/api';
    return 'http://10.0.2.2:8080/api';
  }

  @override
  void initState() {
    super.initState();
    _fetchDepartments();
  }

  Future<void> _fetchDepartments() async {
    setState(() => _isLoading = true);
    try {
      final response = await http.get(Uri.parse('$_baseUrl/departments'));
      if (response.statusCode == 200) {
        final List<dynamic> data = json.decode(response.body);
        setState(() {
          _departments = data.map((json) => Department.fromJson(json)).toList();
        });
      } else {
        _showErrorSnackBar('Erreur de chargement : ${response.statusCode}');
      }
    } catch (e) {
      _showErrorSnackBar('Erreur de connexion au serveur : $e');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _showErrorSnackBar(String message) {
    if (mounted) showAppSnack(context, message, isError: true);
  }

  void _showSuccessSnackBar(String message) {
    if (mounted) showAppSnack(context, message);
  }

  Future<void> _addOrEditDepartment({Department? department}) async {
    final nameController = TextEditingController(text: department?.nomDept ?? '');
    final isEditing = department != null;

    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(isEditing ? 'Modifier le département' : 'Ajouter un département'),
        content: TextField(
          controller: nameController,
          autofocus: true,
          decoration: const InputDecoration(
            labelText: 'Nom du département (ex : TI, DSI, GE)',
            prefixIcon: Icon(Icons.business_outlined),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Annuler'),
          ),
          ElevatedButton(
            onPressed: () async {
              final nom = nameController.text.trim();
              if (nom.isEmpty) {
                showAppSnack(ctx, 'Veuillez entrer un nom', isError: true);
                return;
              }

              final nav = Navigator.of(ctx);
              try {
                if (isEditing) {
                  final res = await http.put(
                    Uri.parse('$_baseUrl/departments/${department.id}'),
                    headers: {'Content-Type': 'application/json'},
                    body: json.encode({'nomDept': nom}),
                  );
                  if (res.statusCode == 200) {
                    _showSuccessSnackBar('Département modifié avec succès');
                  }
                } else {
                  final res = await http.post(
                    Uri.parse('$_baseUrl/departments'),
                    headers: {'Content-Type': 'application/json'},
                    body: json.encode({'nomDept': nom}),
                  );
                  if (res.statusCode == 200 || res.statusCode == 201) {
                    _showSuccessSnackBar('Département ajouté avec succès');
                  }
                }
              } catch (e) {
                _showErrorSnackBar('Erreur : $e');
              }

              if (ctx.mounted) nav.pop();
              _fetchDepartments();
            },
            child: Text(isEditing ? 'Enregistrer' : 'Ajouter'),
          ),
        ],
      ),
    );

    nameController.dispose();
  }

  Future<void> _deleteDepartment(Department dept) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Confirmation de suppression'),
        content: Text(
          'Voulez-vous vraiment supprimer le département "${dept.nomDept}" ?\n\n'
          'Attention : ses classes et étudiants associés peuvent être impactés.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Annuler'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.danger),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Supprimer'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      try {
        final res = await http.delete(Uri.parse('$_baseUrl/departments/${dept.id}'));
        if (res.statusCode == 200 || res.statusCode == 204) {
          _showSuccessSnackBar('Département supprimé avec succès');
        } else {
          _showErrorSnackBar('Erreur de suppression : ${res.statusCode}');
        }
      } catch (e) {
        _showErrorSnackBar('Erreur lors de la suppression : $e');
      }
      _fetchDepartments();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Gestion des départements'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'Actualiser',
            onPressed: _fetchDepartments,
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _departments.isEmpty
              ? AppEmptyState(
                  icon: Icons.business_outlined,
                  title: 'Aucun département',
                  message: 'Créez un département pour organiser vos classes.',
                  action: ElevatedButton.icon(
                    onPressed: () => _addOrEditDepartment(),
                    icon: const Icon(Icons.add),
                    label: const Text('Ajouter un département'),
                  ),
                )
              : RefreshIndicator(
                  onRefresh: _fetchDepartments,
                  child: ListView.builder(
                    padding: const EdgeInsets.all(12),
                    itemCount: _departments.length + 1,
                    itemBuilder: (context, index) {
                      if (index == 0) {
                        return Padding(
                          padding: const EdgeInsets.fromLTRB(4, 4, 4, 10),
                          child: AppSectionHeader(
                            title: 'Départements',
                            subtitle: '${_departments.length} département(s) enregistré(s)',
                          ),
                        );
                      }

                      final dept = _departments[index - 1];
                      return Card(
                        margin: const EdgeInsets.only(bottom: 10),
                        clipBehavior: Clip.antiAlias,
                        child: ListTile(
                          contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                          leading: AppLetterAvatar(name: dept.nomDept),
                          title: Text(
                            dept.nomDept,
                            style: const TextStyle(
                              fontWeight: FontWeight.w600,
                              fontSize: 15,
                              color: AppColors.ink,
                            ),
                          ),
                          subtitle: Padding(
                            padding: const EdgeInsets.only(top: 6),
                            child: AppTag('Code #${dept.id}'),
                          ),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                icon: const Icon(Icons.edit_outlined, color: AppColors.primary),
                                tooltip: 'Modifier',
                                onPressed: () => _addOrEditDepartment(department: dept),
                              ),
                              IconButton(
                                icon: const Icon(Icons.delete_outline, color: AppColors.danger),
                                tooltip: 'Supprimer',
                                onPressed: () => _deleteDepartment(dept),
                              ),
                            ],
                          ),
                          onTap: () {
                            Navigator.pushNamed(
                              context,
                              '/classes',
                              arguments: dept,
                            );
                          },
                        ),
                      );
                    },
                  ),
                ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _addOrEditDepartment(),
        icon: const Icon(Icons.add),
        label: const Text('Département'),
      ),
    );
  }
}
