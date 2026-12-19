import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'app_theme.dart';
import 'user.dart';

class ClassManagementPage extends StatefulWidget {
  const ClassManagementPage({super.key});

  @override
  State<ClassManagementPage> createState() => _ClassManagementPageState();
}

class _ClassManagementPageState extends State<ClassManagementPage> {
  List<SchoolClass> _classes = [];
  List<Department> _departments = [];
  Department? _filterDepartment;
  bool _isLoading = true;
  bool _initializedWithArg = false;

  String get _baseUrl {
    if (kIsWeb) return 'http://localhost:8080/api';
    return 'http://10.0.2.2:8080/api';
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_initializedWithArg) {
      _initializedWithArg = true;
      final arg = ModalRoute.of(context)?.settings.arguments;
      if (arg is Department) {
        _filterDepartment = arg;
      }
      _loadData();
    }
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    try {
      final results = await Future.wait([
        http.get(Uri.parse('$_baseUrl/schoolclasses')),
        http.get(Uri.parse('$_baseUrl/departments')),
      ]);

      final classRes = results[0];
      final deptRes = results[1];

      if (classRes.statusCode == 200) {
        final List<dynamic> cData = json.decode(classRes.body);
        _classes = cData.map((j) => SchoolClass.fromJson(j)).toList();
      }

      if (deptRes.statusCode == 200) {
        final List<dynamic> dData = json.decode(deptRes.body);
        _departments = dData.map((j) => Department.fromJson(j)).toList();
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

  List<SchoolClass> get _filteredClasses {
    if (_filterDepartment == null) return _classes;
    return _classes.where((c) => c.departmentId == _filterDepartment!.id).toList();
  }

  Future<void> _addOrEditClass({SchoolClass? schoolClass}) async {
    final nameController = TextEditingController(text: schoolClass?.name ?? '');
    final levelController = TextEditingController(text: schoolClass?.level ?? '');

    Department? selectedDept;
    if (schoolClass != null && schoolClass.departmentId != null) {
      try {
        selectedDept = _departments.firstWhere((d) => d.id == schoolClass.departmentId);
      } catch (_) {}
    } else if (_filterDepartment != null) {
      selectedDept = _filterDepartment;
    } else if (_departments.isNotEmpty) {
      selectedDept = _departments.first;
    }

    final isEditing = schoolClass != null;

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Text(isEditing ? 'Modifier la classe' : 'Ajouter une classe'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: nameController,
                  autofocus: true,
                  decoration: const InputDecoration(
                    labelText: 'Nom de la classe (ex : DSI33, TI11)',
                    prefixIcon: Icon(Icons.class_outlined),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: levelController,
                  decoration: const InputDecoration(
                    labelText: 'Niveau (ex : 3e année, 1re année)',
                    prefixIcon: Icon(Icons.stairs_outlined),
                  ),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<Department>(
                  initialValue: selectedDept,
                  decoration: const InputDecoration(
                    labelText: 'Département',
                    prefixIcon: Icon(Icons.business_outlined),
                  ),
                  items: _departments.map((d) {
                    return DropdownMenuItem<Department>(
                      value: d,
                      child: Text(d.nomDept),
                    );
                  }).toList(),
                  onChanged: (val) {
                    setDialogState(() => selectedDept = val);
                  },
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Annuler'),
            ),
            ElevatedButton(
              onPressed: () async {
                final name = nameController.text.trim();
                final level = levelController.text.trim();

                if (name.isEmpty) {
                  showAppSnack(ctx, 'Veuillez entrer un nom de classe', isError: true);
                  return;
                }

                final nav = Navigator.of(ctx);
                final payload = {
                  'name': name,
                  'level': level,
                  if (selectedDept != null)
                    'department': {'codDept': selectedDept!.id},
                };

                try {
                  if (isEditing) {
                    final res = await http.put(
                      Uri.parse('$_baseUrl/schoolclasses/${schoolClass.id}'),
                      headers: {'Content-Type': 'application/json'},
                      body: json.encode(payload),
                    );
                    if (res.statusCode == 200) {
                      _showSuccessSnackBar('Classe modifiée avec succès');
                    }
                  } else {
                    final res = await http.post(
                      Uri.parse('$_baseUrl/schoolclasses'),
                      headers: {'Content-Type': 'application/json'},
                      body: json.encode(payload),
                    );
                    if (res.statusCode == 200 || res.statusCode == 201) {
                      _showSuccessSnackBar('Classe ajoutée avec succès');
                    }
                  }
                } catch (e) {
                  _showErrorSnackBar('Erreur : $e');
                }

                if (ctx.mounted) nav.pop();
                _loadData();
              },
              child: Text(isEditing ? 'Enregistrer' : 'Ajouter'),
            ),
          ],
        ),
      ),
    );

    nameController.dispose();
    levelController.dispose();
  }

  Future<void> _deleteClass(SchoolClass sc) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Confirmation de suppression'),
        content: Text(
          'Voulez-vous vraiment supprimer la classe "${sc.name}" ?\n\n'
          'Attention : les étudiants affectés à cette classe seront dissociés.',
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
        final res = await http.delete(Uri.parse('$_baseUrl/schoolclasses/${sc.id}'));
        if (res.statusCode == 200 || res.statusCode == 204) {
          _showSuccessSnackBar('Classe supprimée avec succès');
        } else {
          _showErrorSnackBar('Erreur de suppression : ${res.statusCode}');
        }
      } catch (e) {
        _showErrorSnackBar('Erreur lors de la suppression : $e');
      }
      _loadData();
    }
  }

  @override
  Widget build(BuildContext context) {
    final classesToDisplay = _filteredClasses;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          _filterDepartment != null
              ? 'Classes — ${_filterDepartment!.nomDept}'
              : 'Gestion des classes',
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'Actualiser',
            onPressed: _loadData,
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                if (_departments.isNotEmpty)
                  Container(
                    height: 56,
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                    child: ListView(
                      scrollDirection: Axis.horizontal,
                      children: [
                        Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: FilterChip(
                            label: const Text('Toutes'),
                            selected: _filterDepartment == null,
                            onSelected: (selected) {
                              setState(() => _filterDepartment = null);
                            },
                          ),
                        ),
                        ..._departments.map((dept) {
                          return Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: FilterChip(
                              label: Text(dept.nomDept),
                              selected: _filterDepartment?.id == dept.id,
                              onSelected: (selected) {
                                setState(() {
                                  _filterDepartment = selected ? dept : null;
                                });
                              },
                            ),
                          );
                        }),
                      ],
                    ),
                  ),
                const Divider(height: 1),
                Expanded(
                  child: classesToDisplay.isEmpty
                      ? AppEmptyState(
                          icon: Icons.class_outlined,
                          title: _filterDepartment != null
                              ? 'Aucune classe dans ${_filterDepartment!.nomDept}'
                              : 'Aucune classe',
                          message: 'Créez une classe et rattachez-la à un département.',
                          action: ElevatedButton.icon(
                            onPressed: () => _addOrEditClass(),
                            icon: const Icon(Icons.add),
                            label: const Text('Ajouter une classe'),
                          ),
                        )
                      : RefreshIndicator(
                          onRefresh: _loadData,
                          child: ListView.builder(
                            padding: const EdgeInsets.all(12),
                            itemCount: classesToDisplay.length,
                            itemBuilder: (context, index) {
                              final sc = classesToDisplay[index];
                              return Card(
                                margin: const EdgeInsets.only(bottom: 10),
                                clipBehavior: Clip.antiAlias,
                                child: ListTile(
                                  contentPadding:
                                      const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                                  leading: Container(
                                    width: 44,
                                    height: 44,
                                    decoration: BoxDecoration(
                                      color: AppColors.blueSoft,
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: const Icon(
                                      Icons.groups_rounded,
                                      size: 24,
                                      color: AppColors.primary,
                                    ),
                                  ),
                                  title: Text(
                                    sc.name,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w600,
                                      fontSize: 15,
                                      color: AppColors.ink,
                                    ),
                                  ),
                                  subtitle: Padding(
                                    padding: const EdgeInsets.only(top: 6),
                                    child: Wrap(
                                      spacing: 6,
                                      runSpacing: 4,
                                      children: [
                                        if (sc.level.isNotEmpty) AppTag(sc.level),
                                        if (sc.departmentName != null &&
                                            sc.departmentName!.isNotEmpty)
                                          AppTag(
                                            sc.departmentName!,
                                            foreground: AppColors.goldDark,
                                            background: AppColors.goldSoft,
                                          ),
                                      ],
                                    ),
                                  ),
                                  trailing: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      IconButton(
                                        icon: const Icon(
                                          Icons.edit_outlined,
                                          color: AppColors.primary,
                                        ),
                                        tooltip: 'Modifier',
                                        onPressed: () => _addOrEditClass(schoolClass: sc),
                                      ),
                                      IconButton(
                                        icon: const Icon(
                                          Icons.delete_outline,
                                          color: AppColors.danger,
                                        ),
                                        tooltip: 'Supprimer',
                                        onPressed: () => _deleteClass(sc),
                                      ),
                                    ],
                                  ),
                                  onTap: () {
                                    Navigator.pushNamed(context, '/absences');
                                  },
                                ),
                              );
                            },
                          ),
                        ),
                ),
              ],
            ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _addOrEditClass(),
        icon: const Icon(Icons.add),
        label: const Text('Classe'),
      ),
    );
  }
}
