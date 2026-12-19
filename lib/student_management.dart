import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'app_theme.dart';
import 'user.dart';

class StudentManagementPage extends StatefulWidget {
  const StudentManagementPage({super.key});

  @override
  State<StudentManagementPage> createState() => _StudentManagementPageState();
}

class _StudentManagementPageState extends State<StudentManagementPage> {
  List<Student> _students = [];
  List<SchoolClass> _classes = [];
  bool _isLoading = true;

  String get _baseUrl {
    if (kIsWeb) return 'http://localhost:8080/api';
    return 'http://10.0.2.2:8080/api';
  }

  @override
  void initState() {
    super.initState();
    _fetchStudents();
    _fetchClasses();
  }

  Future<void> _fetchClasses() async {
    try {
      final res = await http.get(Uri.parse('$_baseUrl/schoolclasses'));
      if (res.statusCode == 200) {
        final List<dynamic> data = json.decode(res.body);
        setState(() {
          _classes = data.map((j) => SchoolClass.fromJson(j)).toList();
        });
      }
    } catch (_) {}
  }

  Future<void> _fetchStudents() async {
    setState(() => _isLoading = true);
    try {
      final response = await http.get(Uri.parse('$_baseUrl/students'));
      if (response.statusCode == 200) {
        final List<dynamic> data = json.decode(response.body);
        setState(() {
          _students = data.map((json) => Student.fromJson(json)).toList();
        });
      }
    } catch (e) {
      if (mounted) {
        showAppSnack(context, 'Erreur de chargement : $e', isError: true);
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _addOrEditStudent({Student? student}) async {
    final firstNameController = TextEditingController(text: student?.firstName ?? '');
    final lastNameController = TextEditingController(text: student?.lastName ?? '');
    final emailController = TextEditingController(text: student?.email ?? '');
    final regNumController = TextEditingController(text: student?.registrationNumber ?? '');

    SchoolClass? selectedClass = student?.schoolClass != null
        ? _classes.where((c) => c.id == student!.schoolClass!.id).firstOrNull
        : null;

    final isEditing = student != null;

    await showDialog(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: Text(isEditing ? 'Modifier l\'étudiant' : 'Ajouter un étudiant'),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: firstNameController,
                      decoration: const InputDecoration(labelText: 'Prénom'),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: lastNameController,
                      decoration: const InputDecoration(labelText: 'Nom'),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: emailController,
                      keyboardType: TextInputType.emailAddress,
                      decoration: const InputDecoration(labelText: 'Email'),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: regNumController,
                      decoration: const InputDecoration(labelText: 'Numéro d\'inscription'),
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<SchoolClass>(
                      initialValue: selectedClass,
                      decoration: const InputDecoration(
                        labelText: 'Classe *',
                        prefixIcon: Icon(Icons.class_outlined),
                      ),
                      hint: const Text('Sélectionner une classe'),
                      items: _classes.map((c) {
                        return DropdownMenuItem<SchoolClass>(
                          value: c,
                          child: Text('${c.name} (${c.level})'),
                        );
                      }).toList(),
                      onChanged: (c) => setDialogState(() => selectedClass = c),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext),
                  child: const Text('Annuler'),
                ),
                ElevatedButton(
                  onPressed: () async {
                    if (selectedClass == null) {
                      showAppSnack(
                        dialogContext,
                        'Veuillez sélectionner une classe',
                        isError: true,
                      );
                      return;
                    }

                    final Map<String, dynamic> body = {
                      'firstName': firstNameController.text.trim(),
                      'lastName': lastNameController.text.trim(),
                      'email': emailController.text.trim(),
                      'registrationNumber': regNumController.text.trim(),
                      'nce': student?.nce ?? 'E${DateTime.now().millisecondsSinceEpoch % 10000}',
                      'schoolClass': {'id': selectedClass!.id},
                    };

                    final nav = Navigator.of(dialogContext);
                    try {
                      if (isEditing) {
                        await http.put(
                          Uri.parse('$_baseUrl/students/${student.id}'),
                          headers: {'Content-Type': 'application/json'},
                          body: json.encode(body),
                        );
                      } else {
                        await http.post(
                          Uri.parse('$_baseUrl/students'),
                          headers: {'Content-Type': 'application/json'},
                          body: json.encode(body),
                        );
                      }
                      if (dialogContext.mounted) nav.pop();
                      _fetchStudents();
                    } catch (e) {
                      if (dialogContext.mounted) {
                        showAppSnack(dialogContext, 'Erreur : $e', isError: true);
                      }
                    }
                  },
                  child: Text(isEditing ? 'Enregistrer' : 'Ajouter'),
                ),
              ],
            );
          },
        );
      },
    );

    firstNameController.dispose();
    lastNameController.dispose();
    emailController.dispose();
    regNumController.dispose();
  }

  Future<void> _deleteStudent(int id) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Confirmation'),
        content: const Text('Voulez-vous vraiment supprimer cet étudiant ?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Annuler'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.danger),
            child: const Text('Supprimer'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      try {
        await http.delete(Uri.parse('$_baseUrl/students/$id'));
        if (mounted) showAppSnack(context, 'Étudiant supprimé avec succès');
        _fetchStudents();
      } catch (e) {
        if (mounted) showAppSnack(context, 'Erreur lors de la suppression : $e', isError: true);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Gestion des étudiants'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'Actualiser',
            onPressed: _fetchStudents,
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _students.isEmpty
              ? AppEmptyState(
                  icon: Icons.school_outlined,
                  title: 'Aucun étudiant',
                  message: 'Ajoutez votre premier étudiant pour commencer.',
                  action: ElevatedButton.icon(
                    onPressed: () => _addOrEditStudent(),
                    icon: const Icon(Icons.add),
                    label: const Text('Ajouter un étudiant'),
                  ),
                )
              : RefreshIndicator(
                  onRefresh: _fetchStudents,
                  child: ListView.builder(
                    padding: const EdgeInsets.all(12),
                    itemCount: _students.length,
                    itemBuilder: (context, index) {
                      final student = _students[index];
                      return Card(
                        margin: const EdgeInsets.only(bottom: 10),
                        clipBehavior: Clip.antiAlias,
                        child: ListTile(
                          contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                          leading: AppLetterAvatar(name: student.firstName),
                          title: Text(
                            '${student.firstName} ${student.lastName}'.trim(),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontWeight: FontWeight.w600,
                              fontSize: 15,
                              color: AppColors.ink,
                            ),
                          ),
                          subtitle: Padding(
                            padding: const EdgeInsets.only(top: 4),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  student.email.isEmpty ? '—' : student.email,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                const SizedBox(height: 6),
                                Wrap(
                                  spacing: 6,
                                  runSpacing: 4,
                                  children: [
                                    AppTag('N° ${student.registrationNumber}'),
                                    if (student.schoolClass != null)
                                      AppTag(
                                        student.schoolClass!.name,
                                        foreground: AppColors.goldDark,
                                        background: AppColors.goldSoft,
                                      ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          isThreeLine: true,
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                icon: const Icon(Icons.edit_outlined, color: AppColors.primary),
                                tooltip: 'Modifier',
                                onPressed: () => _addOrEditStudent(student: student),
                              ),
                              IconButton(
                                icon: const Icon(Icons.delete_outline, color: AppColors.danger),
                                tooltip: 'Supprimer',
                                onPressed: () => _deleteStudent(student.id!),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _addOrEditStudent(),
        icon: const Icon(Icons.add),
        label: const Text('Étudiant'),
      ),
    );
  }
}
