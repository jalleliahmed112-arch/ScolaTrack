import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'user.dart';

class AbsenceManagementPage extends StatefulWidget {
  const AbsenceManagementPage({super.key});

  @override
  State<AbsenceManagementPage> createState() => _AbsenceManagementPageState();
}

class _AbsenceManagementPageState extends State<AbsenceManagementPage>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  List<Department> _departments = [];
  List<SchoolClass> _classes = [];
  List<Student> _students = [];
  List<Matiere> _matieres = [];
  List<Absence> _absences = [];
  List<AbsenceSummary> _summaries = [];

  Department? _selectedDepartment;
  SchoolClass? _selectedClass;
  Student? _selectedStudent;

  bool _isLoading = false;

  String get _baseUrl {
    if (kIsWeb) return 'http://localhost:8080/api';
    return 'http://10.0.2.2:8080/api';
  }

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _loadInitialData();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadInitialData() async {
    setState(() => _isLoading = true);
    try {
      final deptRes = await http.get(Uri.parse('$_baseUrl/departments'));
      final matRes = await http.get(Uri.parse('$_baseUrl/matieres'));
      final classRes = await http.get(Uri.parse('$_baseUrl/schoolclasses'));

      if (deptRes.statusCode == 200) {
        final List<dynamic> dData = json.decode(deptRes.body);
        _departments = dData.map((j) => Department.fromJson(j)).toList();
      }

      if (matRes.statusCode == 200) {
        final List<dynamic> mData = json.decode(matRes.body);
        _matieres = mData.map((j) => Matiere.fromJson(j)).toList();
      }

      if (classRes.statusCode == 200) {
        final List<dynamic> cData = json.decode(classRes.body);
        _classes = cData.map((j) => SchoolClass.fromJson(j)).toList();
      }

      if (_departments.isNotEmpty) {
        _onDepartmentSelected(_departments.first);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erreur de connexion au serveur backend: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _onDepartmentSelected(Department? dept) {
    setState(() {
      _selectedDepartment = dept;
      _selectedClass = null;
      _selectedStudent = null;
      _students = [];
      _absences = [];
      _summaries = [];
    });

    if (dept != null) {
      _fetchClassesByDepartment(dept.id);
    }
  }

  Future<void> _fetchClassesByDepartment(int deptId) async {
    try {
      final response = await http.get(Uri.parse('$_baseUrl/schoolclasses/department/$deptId'));
      if (response.statusCode == 200) {
        final List<dynamic> data = json.decode(response.body);
        setState(() {
          _classes = data.map((j) => SchoolClass.fromJson(j)).toList();
          if (_classes.isNotEmpty) {
            _onClassSelected(_classes.first);
          }
        });
      }
    } catch (_) {
      setState(() {
        final filtered = _classes.where((c) => c.departmentId == deptId).toList();
        if (filtered.isNotEmpty) _onClassSelected(filtered.first);
      });
    }
  }

  void _onClassSelected(SchoolClass? scClass) {
    setState(() {
      _selectedClass = scClass;
      _selectedStudent = null;
      _absences = [];
      _summaries = [];
    });

    if (scClass != null) {
      _fetchStudentsByClass(scClass.id);
    }
  }

  Future<void> _fetchStudentsByClass(int classId) async {
    try {
      final response = await http.get(Uri.parse('$_baseUrl/students/class/$classId'));
      if (response.statusCode == 200) {
        final List<dynamic> data = json.decode(response.body);
        setState(() {
          _students = data.map((j) => Student.fromJson(j)).toList();
          if (_students.isNotEmpty) {
            _onStudentSelected(_students.first);
          }
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erreur chargement étudiants: $e')),
        );
      }
    }
  }

  void _onStudentSelected(Student? student) {
    setState(() {
      _selectedStudent = student;
    });

    if (student != null && student.id != null) {
      _fetchAbsencesAndSummary(student.id!);
    }
  }

  Future<void> _fetchAbsencesAndSummary(int studentId) async {
    try {
      final absRes = await http.get(Uri.parse('$_baseUrl/absences/student/$studentId'));
      final sumRes = await http.get(Uri.parse('$_baseUrl/absences/summary/$studentId'));

      if (absRes.statusCode == 200) {
        final List<dynamic> aData = json.decode(absRes.body);
        setState(() {
          _absences = aData.map((j) => Absence.fromJson(j)).toList();
        });
      }

      if (sumRes.statusCode == 200) {
        final List<dynamic> sData = json.decode(sumRes.body);
        setState(() {
          _summaries = sData.map((j) => AbsenceSummary.fromJson(j)).toList();
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erreur lors du chargement des absences: $e')),
        );
      }
    }
  }

  Future<void> _addOrEditAbsence({Absence? absence}) async {
    if (_selectedStudent == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Veuillez sélectionner un étudiant d\'abord.')),
      );
      return;
    }

    final dateController = TextEditingController(
        text: absence?.dateA ?? DateTime.now().toString().split(' ')[0]);
    final nhaController =
        TextEditingController(text: absence?.nha != null ? absence!.nha.toString() : '1.5');
    Matiere? selectedMatiere = absence?.matiere ?? (_matieres.isNotEmpty ? _matieres.first : null);

    final isEditing = absence != null;

    await showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(isEditing ? 'Modifier Absence' : 'Ajouter une Absence'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: dateController,
                  decoration: const InputDecoration(
                    labelText: 'Date d\'absence (ex: 11-11-2025)',
                    prefixIcon: Icon(Icons.calendar_today),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: nhaController,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(
                    labelText: 'Nombre d\'heures (NHA)',
                    prefixIcon: Icon(Icons.timer),
                  ),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<Matiere>(
                  initialValue: selectedMatiere,
                  decoration: const InputDecoration(
                    labelText: 'Matière',
                    prefixIcon: Icon(Icons.book),
                  ),
                  items: _matieres.map((m) {
                    return DropdownMenuItem<Matiere>(
                      value: m,
                      child: Text('${m.intMat} - ${m.description}'),
                    );
                  }).toList(),
                  onChanged: (val) => setDialogState(() => selectedMatiere = val),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Annuler'),
            ),
            ElevatedButton(
              onPressed: () async {
                final nhaVal = double.tryParse(nhaController.text.trim()) ?? 1.5;
                final newAbs = Absence(
                  id: absence?.id,
                  dateA: dateController.text.trim(),
                  nha: nhaVal,
                  student: _selectedStudent,
                  matiere: selectedMatiere,
                );

                final nav = Navigator.of(context);
                if (isEditing) {
                  await http.put(
                    Uri.parse('$_baseUrl/absences/${absence.id}'),
                    headers: {'Content-Type': 'application/json'},
                    body: json.encode(newAbs.toJson()),
                  );
                } else {
                  await http.post(
                    Uri.parse('$_baseUrl/absences'),
                    headers: {'Content-Type': 'application/json'},
                    body: json.encode(newAbs.toJson()),
                  );
                }

                nav.pop();
                if (_selectedStudent?.id != null) {
                  _fetchAbsencesAndSummary(_selectedStudent!.id!);
                }
              },
              child: Text(isEditing ? 'Enregistrer' : 'Ajouter'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _deleteAbsence(int id) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Confirmation'),
        content: const Text('Supprimer cette absence ?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Non'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Oui'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      await http.delete(Uri.parse('$_baseUrl/absences/$id'));
      if (_selectedStudent?.id != null) {
        _fetchAbsencesAndSummary(_selectedStudent!.id!);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Suite TP7 : Gestion des Absences'),
        backgroundColor: Colors.indigo,
        foregroundColor: Colors.white,
        bottom: TabBar(
          controller: _tabController,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white70,
          indicatorColor: Colors.amber,
          tabs: const [
            Tab(icon: Icon(Icons.edit_calendar), text: 'Saisie & Liste'),
            Tab(icon: Icon(Icons.bar_chart), text: 'Bilan & Courbe'),
          ],
        ),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : TabBarView(
              controller: _tabController,
              children: [
                _buildSaisieTab(),
                _buildBilanTab(),
              ],
            ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _addOrEditAbsence(),
        backgroundColor: Colors.indigo,
        child: const Icon(Icons.add, color: Colors.white),
      ),
    );
  }

  Widget _buildSaisieTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Cascading selections
          Card(
            elevation: 3,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Sélection :',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.indigo),
                  ),
                  const SizedBox(height: 12),
                  // Dropdown 1: Département
                  DropdownButtonFormField<Department>(
                    initialValue: _selectedDepartment,
                    decoration: const InputDecoration(
                      labelText: '1. Département',
                      border: OutlineInputBorder(),
                      prefixIcon: Icon(Icons.business),
                    ),
                    items: _departments.map((d) {
                      return DropdownMenuItem(value: d, child: Text(d.nomDept));
                    }).toList(),
                    onChanged: _onDepartmentSelected,
                  ),
                  const SizedBox(height: 12),

                  // Dropdown 2: Classe
                  DropdownButtonFormField<SchoolClass>(
                    initialValue: _selectedClass,
                    decoration: const InputDecoration(
                      labelText: '2. Classe',
                      border: OutlineInputBorder(),
                      prefixIcon: Icon(Icons.class_),
                    ),
                    items: _classes.map((c) {
                      return DropdownMenuItem(value: c, child: Text(c.name));
                    }).toList(),
                    onChanged: _onClassSelected,
                  ),
                  const SizedBox(height: 12),

                  // Dropdown 3: Etudiant
                  DropdownButtonFormField<Student>(
                    initialValue: _selectedStudent,
                    decoration: const InputDecoration(
                      labelText: '3. Étudiant (NCE)',
                      border: OutlineInputBorder(),
                      prefixIcon: Icon(Icons.person),
                    ),
                    items: _students.map((s) {
                      return DropdownMenuItem(
                        value: s,
                        child: Text('${s.nce} - ${s.firstName} ${s.lastName}'),
                      );
                    }).toList(),
                    onChanged: _onStudentSelected,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),

          // Student Details Read-only TextFields
          Card(
            elevation: 3,
            color: Colors.indigo.shade50,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Détails Étudiant Sélectionné :',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          readOnly: true,
                          controller: TextEditingController(text: _selectedStudent?.firstName ?? ''),
                          decoration: const InputDecoration(
                            labelText: 'Nom',
                            border: OutlineInputBorder(),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: TextField(
                          readOnly: true,
                          controller: TextEditingController(text: _selectedStudent?.lastName ?? ''),
                          decoration: const InputDecoration(
                            labelText: 'Prénom',
                            border: OutlineInputBorder(),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),

          const Text(
            'Tableau des Absences :',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.indigo),
          ),
          const SizedBox(height: 8),

          _absences.isEmpty
              ? const Padding(
                  padding: EdgeInsets.all(24.0),
                  child: Center(child: Text('Aucune absence enregistrée pour cet étudiant.')),
                )
              : Card(
                  elevation: 4,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: DataTable(
                      columns: const [
                        DataColumn(label: Text('DateA', style: TextStyle(fontWeight: FontWeight.bold))),
                        DataColumn(label: Text('CodMat', style: TextStyle(fontWeight: FontWeight.bold))),
                        DataColumn(label: Text('NHA', style: TextStyle(fontWeight: FontWeight.bold))),
                        DataColumn(label: Text('Actions', style: TextStyle(fontWeight: FontWeight.bold))),
                      ],
                      rows: _absences.map((abs) {
                        return DataRow(cells: [
                          DataCell(Text(abs.dateA)),
                          DataCell(Text(abs.matiere?.intMat ?? 'N/A')),
                          DataCell(Text('${abs.nha} h')),
                          DataCell(
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                IconButton(
                                  icon: const Icon(Icons.edit, color: Colors.blue),
                                  onPressed: () => _addOrEditAbsence(absence: abs),
                                ),
                                IconButton(
                                  icon: const Icon(Icons.delete, color: Colors.red),
                                  onPressed: () => _deleteAbsence(abs.id!),
                                ),
                              ],
                            ),
                          ),
                        ]);
                      }).toList(),
                    ),
                  ),
                ),
          const SizedBox(height: 80),
        ],
      ),
    );
  }

  Widget _buildBilanTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header info
          Card(
            color: Colors.indigo.shade100,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Classe : ${_selectedClass?.name ?? 'N/A'}    Département : ${_selectedDepartment?.nomDept ?? 'N/A'}',
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Etudiant : ${_selectedStudent?.nce ?? 'N/A'}    Nom : ${_selectedStudent?.firstName ?? ''}   Prénom : ${_selectedStudent?.lastName ?? ''}',
                    style: const TextStyle(fontSize: 15),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),

          const Text(
            'Total des absences par matière :',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.indigo),
          ),
          const SizedBox(height: 12),

          // Table summary
          Card(
            elevation: 3,
            child: SizedBox(
              width: double.infinity,
              child: DataTable(
                columns: const [
                  DataColumn(label: Text('CodMat', style: TextStyle(fontWeight: FontWeight.bold))),
                  DataColumn(label: Text('Total NHA', style: TextStyle(fontWeight: FontWeight.bold))),
                ],
                rows: _summaries.map((s) {
                  return DataRow(cells: [
                    DataCell(Text(s.codMat, style: const TextStyle(fontWeight: FontWeight.w600))),
                    DataCell(Text('${s.totalNha} heures')),
                  ]);
                }).toList(),
              ),
            ),
          ),
          const SizedBox(height: 28),

          const Text(
            'Représentation Graphique des Absences :',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.indigo),
          ),
          const SizedBox(height: 16),

          // Custom Bar Chart Representation
          Card(
            elevation: 4,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            child: Padding(
              padding: const EdgeInsets.all(20.0),
              child: _summaries.isEmpty
                  ? const SizedBox(
                      height: 150,
                      child: Center(child: Text('Aucune donnée à afficher dans le graphique.')),
                    )
                  : _buildBarChartWidget(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBarChartWidget() {
    double maxNha = 0;
    for (var s in _summaries) {
      if (s.totalNha > maxNha) maxNha = s.totalNha;
    }
    if (maxNha == 0) maxNha = 10;

    return Column(
      children: [
        const SizedBox(height: 10),
        SizedBox(
          height: 220,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: _summaries.map((s) {
              final double heightFactor = (s.totalNha / maxNha).clamp(0.05, 1.0);
              return Column(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Text(
                    '${s.totalNha}h',
                    style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.indigo),
                  ),
                  const SizedBox(height: 6),
                  Container(
                    width: 40,
                    height: 160 * heightFactor,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [Colors.indigo.shade400, Colors.deepPurple.shade700],
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                      ),
                      borderRadius: const BorderRadius.vertical(top: Radius.circular(8)),
                      boxShadow: const [
                        BoxShadow(color: Colors.black12, blurRadius: 4, offset: Offset(2, 2)),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    s.codMat,
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                  ),
                ],
              );
            }).toList(),
          ),
        ),
        const SizedBox(height: 12),
        const Divider(),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(width: 14, height: 14, color: Colors.indigo),
            const SizedBox(width: 6),
            const Text('NHA : Nombre d\'heures d\'absence par matière', style: TextStyle(fontSize: 12)),
          ],
        ),
      ],
    );
  }
}
