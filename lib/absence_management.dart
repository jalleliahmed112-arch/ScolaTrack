import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'app_theme.dart';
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
        showAppSnack(context, 'Erreur de connexion au serveur backend : $e', isError: true);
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
      // Fallback local filter if endpoint differs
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
        showAppSnack(context, 'Erreur chargement étudiants : $e', isError: true);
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
        showAppSnack(context, 'Erreur lors du chargement des absences : $e', isError: true);
      }
    }
  }

  Future<void> _addOrEditAbsence({Absence? absence}) async {
    if (_selectedStudent == null) {
      showAppSnack(context, 'Veuillez sélectionner un étudiant d\'abord.', isError: true);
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
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(isEditing ? 'Modifier l\'absence' : 'Ajouter une absence'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: dateController,
                  decoration: const InputDecoration(
                    labelText: 'Date d\'absence (ex : 11-11-2025)',
                    prefixIcon: Icon(Icons.calendar_today_outlined),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: nhaController,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(
                    labelText: 'Nombre d\'heures (NHA)',
                    prefixIcon: Icon(Icons.timer_outlined),
                  ),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<Matiere>(
                  initialValue: selectedMatiere,
                  decoration: const InputDecoration(
                    labelText: 'Matière',
                    prefixIcon: Icon(Icons.menu_book_outlined),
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
              onPressed: () => Navigator.pop(dialogContext),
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

                final nav = Navigator.of(dialogContext);
                try {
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
                  if (dialogContext.mounted) nav.pop();
                  if (_selectedStudent?.id != null) {
                    _fetchAbsencesAndSummary(_selectedStudent!.id!);
                  }
                } catch (e) {
                  if (dialogContext.mounted) {
                    showAppSnack(dialogContext, 'Erreur : $e', isError: true);
                  }
                }
              },
              child: Text(isEditing ? 'Enregistrer' : 'Ajouter'),
            ),
          ],
        ),
      ),
    );

    dateController.dispose();
    nhaController.dispose();
  }

  Future<void> _deleteAbsence(int id) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Confirmation'),
        content: const Text('Supprimer cette absence ?'),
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
        await http.delete(Uri.parse('$_baseUrl/absences/$id'));
        if (mounted) showAppSnack(context, 'Absence supprimée avec succès');
        if (_selectedStudent?.id != null) {
          _fetchAbsencesAndSummary(_selectedStudent!.id!);
        }
      } catch (e) {
        if (mounted) showAppSnack(context, 'Erreur lors de la suppression : $e', isError: true);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Gestion des absences'),
        bottom: TabBar(
          controller: _tabController,
          labelColor: AppColors.white,
          unselectedLabelColor: Colors.white70,
          indicatorColor: AppColors.gold,
          indicatorWeight: 3,
          tabs: const [
            Tab(icon: Icon(Icons.edit_calendar_outlined), text: 'Saisie & liste'),
            Tab(icon: Icon(Icons.bar_chart_rounded), text: 'Bilan & courbe'),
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
        tooltip: 'Ajouter une absence',
        child: const Icon(Icons.add),
      ),
    );
  }

  Widget _buildSaisieTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const AppSectionHeader(
                    title: 'Sélection',
                    subtitle: 'Département, classe puis étudiant',
                  ),
                  const SizedBox(height: 16),
                  AppDropdown<Department>(
                    label: '1. Département',
                    icon: Icons.business_outlined,
                    value: _selectedDepartment,
                    hint: 'Sélectionner un département',
                    items: _departments.map((d) {
                      return DropdownMenuItem(value: d, child: Text(d.nomDept));
                    }).toList(),
                    onChanged: _onDepartmentSelected,
                  ),
                  const SizedBox(height: 12),
                  AppDropdown<SchoolClass>(
                    label: '2. Classe',
                    icon: Icons.class_outlined,
                    value: _selectedClass,
                    hint: 'Sélectionner une classe',
                    items: _classes.map((c) {
                      return DropdownMenuItem(value: c, child: Text(c.name));
                    }).toList(),
                    onChanged: _onClassSelected,
                  ),
                  const SizedBox(height: 12),
                  AppDropdown<Student>(
                    label: '3. Étudiant (NCE)',
                    icon: Icons.person_outline,
                    value: _selectedStudent,
                    hint: 'Sélectionner un étudiant',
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
          Card(
            color: AppColors.blueSoft,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const AppSectionHeader(title: 'Étudiant sélectionné'),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: _readOnlyField('Prénom', _selectedStudent?.firstName ?? ''),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _readOnlyField('Nom', _selectedStudent?.lastName ?? ''),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  _readOnlyField('Matricule (NCE)', _selectedStudent?.nce ?? ''),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),
          const AppSectionHeader(
            title: 'Absences enregistrées',
            subtitle: 'Historique de l\'étudiant sélectionné',
          ),
          const SizedBox(height: 10),
          _absences.isEmpty
              ? const Card(
                  child: Padding(
                    padding: EdgeInsets.symmetric(vertical: 8),
                    child: AppEmptyState(
                      icon: Icons.event_available_outlined,
                      title: 'Aucune absence',
                      message: 'Aucune absence n\'est enregistrée pour cet étudiant.',
                    ),
                  ),
                )
              : Card(
                  clipBehavior: Clip.antiAlias,
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: DataTable(
                      headingRowColor: const WidgetStatePropertyAll(AppColors.blueSoft),
                      headingTextStyle: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: AppColors.inkSoft,
                      ),
                      dataTextStyle: const TextStyle(fontSize: 13.5, color: AppColors.ink),
                      columns: const [
                        DataColumn(label: Text('Date')),
                        DataColumn(label: Text('Matière')),
                        DataColumn(label: Text('NHA')),
                        DataColumn(label: Text('Actions')),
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
                                  icon: const Icon(Icons.edit_outlined, color: AppColors.primary),
                                  tooltip: 'Modifier',
                                  onPressed: () => _addOrEditAbsence(absence: abs),
                                ),
                                IconButton(
                                  icon: const Icon(Icons.delete_outline, color: AppColors.danger),
                                  tooltip: 'Supprimer',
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

  Widget _readOnlyField(String label, String value) {
    return InputDecorator(
      decoration: InputDecoration(labelText: label, isDense: true),
      child: Text(
        value.isEmpty ? '—' : value,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w600,
          color: AppColors.ink,
        ),
      ),
    );
  }

  Widget _buildBilanTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Card(
            color: AppColors.blueSoft,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const AppSectionHeader(title: 'Récapitulatif'),
                  const SizedBox(height: 12),
                  _infoLine('Classe', _selectedClass?.name ?? 'N/A'),
                  const SizedBox(height: 6),
                  _infoLine('Département', _selectedDepartment?.nomDept ?? 'N/A'),
                  const SizedBox(height: 6),
                  _infoLine(
                    'Étudiant',
                    _selectedStudent == null
                        ? 'N/A'
                        : '${_selectedStudent!.firstName} ${_selectedStudent!.lastName} (${_selectedStudent!.nce})',
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),
          const AppSectionHeader(
            title: 'Total des absences par matière',
            subtitle: 'Heures cumulées (NHA)',
          ),
          const SizedBox(height: 10),
          Card(
            clipBehavior: Clip.antiAlias,
            child: _summaries.isEmpty
                ? const Padding(
                    padding: EdgeInsets.symmetric(vertical: 8),
                    child: AppEmptyState(
                      icon: Icons.table_chart_outlined,
                      title: 'Aucune donnée',
                      message: 'Les totaux apparaîtront après la saisie d\'absences.',
                    ),
                  )
                : SizedBox(
                    width: double.infinity,
                    child: DataTable(
                      headingRowColor: const WidgetStatePropertyAll(AppColors.blueSoft),
                      headingTextStyle: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: AppColors.inkSoft,
                      ),
                      dataTextStyle: const TextStyle(fontSize: 13.5, color: AppColors.ink),
                      columns: const [
                        DataColumn(label: Text('Matière')),
                        DataColumn(label: Text('Total NHA')),
                      ],
                      rows: _summaries.map((s) {
                        return DataRow(cells: [
                          DataCell(
                            Text(s.codMat, style: const TextStyle(fontWeight: FontWeight.w600)),
                          ),
                          DataCell(Text('${s.totalNha} heures')),
                        ]);
                      }).toList(),
                    ),
                  ),
          ),
          const SizedBox(height: 24),
          const AppSectionHeader(
            title: 'Représentation graphique',
            subtitle: 'Répartition des absences par matière',
          ),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: _summaries.isEmpty
                  ? const SizedBox(
                      height: 150,
                      child: Center(child: Text('Aucune donnée à afficher dans le graphique.')),
                    )
                  : _buildBarChartWidget(),
            ),
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  Widget _infoLine(String label, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 110,
          child: Text(
            label,
            style: const TextStyle(fontSize: 12.5, color: AppColors.inkSoft),
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: const TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w600,
              color: AppColors.ink,
            ),
          ),
        ),
      ],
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
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 12,
                      color: AppColors.primary,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Container(
                    width: 42,
                    height: 160 * heightFactor,
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        colors: [AppColors.primary, AppColors.navy],
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                      ),
                      borderRadius: BorderRadius.vertical(top: Radius.circular(8)),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    s.codMat,
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 12.5,
                      color: AppColors.ink,
                    ),
                  ),
                ],
              );
            }).toList(),
          ),
        ),
        const SizedBox(height: 12),
        const Divider(),
        const SizedBox(height: 12),
        const Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            SizedBox(
              width: 14,
              height: 14,
              child: DecoratedBox(
                decoration: BoxDecoration(color: AppColors.primary),
              ),
            ),
            SizedBox(width: 6),
            Text(
              'NHA : nombre d\'heures d\'absence par matière',
              style: TextStyle(fontSize: 12, color: AppColors.inkSoft),
            ),
          ],
        ),
      ],
    );
  }
}
