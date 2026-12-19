import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'app_theme.dart';
import 'user.dart';

class AbsencePrevisionPage extends StatefulWidget {
  const AbsencePrevisionPage({super.key});

  @override
  State<AbsencePrevisionPage> createState() => _AbsencePrevisionPageState();
}

class _AbsencePrevisionPageState extends State<AbsencePrevisionPage> {
  List<SchoolClass> _classes = [];
  List<ClassMatiereInfo> _matieres = [];
  List<Student> _students = [];

  SchoolClass? _selectedClass;
  ClassMatiereInfo? _selectedMatiere;
  DateTime _selectedDate = DateTime.now();

  final Map<int, TextEditingController> _nhaControllers = {};

  bool _isLoadingClasses = true;
  bool _isLoadingDetails = false;
  bool _isSaving = false;

  String get _baseUrl {
    if (kIsWeb) return 'http://localhost:8080/api';
    return 'http://10.0.2.2:8080/api';
  }

  String get _formattedDate {
    final d = _selectedDate.day.toString().padLeft(2, '0');
    final m = _selectedDate.month.toString().padLeft(2, '0');
    final y = _selectedDate.year.toString();
    return '$d-$m-$y';
  }

  @override
  void initState() {
    super.initState();
    _loadClasses();
  }

  @override
  void dispose() {
    for (final c in _nhaControllers.values) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _loadClasses() async {
    setState(() => _isLoadingClasses = true);
    try {
      final res = await http.get(Uri.parse('$_baseUrl/schoolclasses'));
      if (res.statusCode == 200) {
        final List<dynamic> data = json.decode(res.body);
        setState(() {
          _classes = data.map((j) => SchoolClass.fromJson(j)).toList();
          if (_classes.isNotEmpty) {
            _onClassSelected(_classes.first);
          }
        });
      }
    } catch (e) {
      _showSnackBar('Erreur de chargement des classes : $e', isError: true);
    } finally {
      if (mounted) setState(() => _isLoadingClasses = false);
    }
  }

  Future<void> _onClassSelected(SchoolClass? sc) async {
    if (sc == null) return;
    setState(() {
      _selectedClass = sc;
      _selectedMatiere = null;
      _matieres = [];
      _students = [];
      _clearControllers();
      _isLoadingDetails = true;
    });

    try {
      final results = await Future.wait([
        http.get(Uri.parse('$_baseUrl/schoolclasses/${sc.id}/matieres')),
        http.get(Uri.parse('$_baseUrl/students/class/${sc.id}')),
      ]);

      final matRes = results[0];
      final studRes = results[1];

      if (matRes.statusCode == 200) {
        final List<dynamic> mData = json.decode(matRes.body);
        _matieres = mData.map((j) => ClassMatiereInfo.fromJson(j)).toList();
        if (_matieres.isNotEmpty) {
          _selectedMatiere = _matieres.first;
        }
      }

      if (studRes.statusCode == 200) {
        final List<dynamic> sData = json.decode(studRes.body);
        _students = sData.map((j) => Student.fromJson(j)).toList();
        for (final s in _students) {
          if (s.id != null) {
            _nhaControllers[s.id!] = TextEditingController(text: '0');
          }
        }
      }

      if (_selectedMatiere != null) {
        await _checkExistingAbsences();
      }
    } catch (e) {
      _showSnackBar('Erreur de chargement des détails : $e', isError: true);
    } finally {
      if (mounted) setState(() => _isLoadingDetails = false);
    }
  }

  Future<void> _onMatiereSelected(ClassMatiereInfo? mat) async {
    setState(() => _selectedMatiere = mat);
    if (mat != null) {
      await _checkExistingAbsences();
    }
  }

  Future<void> _onDateChanged(DateTime newDate) async {
    setState(() => _selectedDate = newDate);
    if (_selectedMatiere != null) {
      await _checkExistingAbsences();
    }
  }

  Future<void> _checkExistingAbsences() async {
    if (_selectedMatiere == null) return;

    for (final c in _nhaControllers.values) {
      c.text = '0';
    }

    try {
      final res = await http.get(Uri.parse(
        '$_baseUrl/absences/check-existing?codMat=${_selectedMatiere!.codMat}&dateA=$_formattedDate',
      ));
      if (res.statusCode == 200) {
        final List<dynamic> data = json.decode(res.body);
        for (final item in data) {
          if (item['student'] != null && item['student']['id'] != null) {
            final int sId = item['student']['id'];
            final nha = item['nha'];
            if (_nhaControllers.containsKey(sId) && nha != null) {
              _nhaControllers[sId]!.text = nha.toString();
            }
          }
        }
      }
    } catch (e) {
      debugPrint('Note: unable to check existing: $e');
    }
  }

  void _clearControllers() {
    for (final c in _nhaControllers.values) {
      c.dispose();
    }
    _nhaControllers.clear();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2035),
    );
    if (picked != null) {
      _onDateChanged(picked);
    }
  }

  Future<void> _saveAbsences() async {
    if (_selectedClass == null) {
      _showSnackBar('Veuillez sélectionner une classe', isError: true);
      return;
    }
    if (_selectedMatiere == null) {
      _showSnackBar('Veuillez sélectionner une matière', isError: true);
      return;
    }
    if (_students.isEmpty) {
      _showSnackBar('Aucun étudiant dans cette classe', isError: true);
      return;
    }

    final List<Map<String, dynamic>> records = [];
    for (final s in _students) {
      if (s.id == null) continue;
      final controller = _nhaControllers[s.id!];
      final text = controller?.text.trim() ?? '0';
      double nha;
      try {
        nha = double.parse(text);
      } catch (_) {
        _showSnackBar('Valeur d\'absence invalide pour ${s.firstName} ${s.lastName}', isError: true);
        return;
      }

      if (nha < 0) {
        _showSnackBar('NHA doit être un nombre positif ou nul (${s.firstName})', isError: true);
        return;
      }

      records.add({
        'studentId': s.id,
        'nha': nha,
      });
    }

    setState(() => _isSaving = true);
    try {
      final payload = {
        'codMat': _selectedMatiere!.codMat,
        'dateA': _formattedDate,
        'records': records,
      };

      final res = await http.post(
        Uri.parse('$_baseUrl/absences/prevision'),
        headers: {'Content-Type': 'application/json'},
        body: json.encode(payload),
      );

      if (res.statusCode == 200) {
        final data = json.decode(res.body);
        final message = data['message'] ?? 'Absences enregistrées avec succès !';
        _showSnackBar(message, isError: false);
      } else {
        _showSnackBar('Erreur lors de l\'enregistrement (${res.statusCode})', isError: true);
      }
    } catch (e) {
      _showSnackBar('Erreur de connexion : $e', isError: true);
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  void _showSnackBar(String msg, {bool isError = false}) {
    if (!mounted) return;
    showAppSnack(context, msg, isError: isError);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Prévision des absences')),
      body: _isLoadingClasses
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const AppSectionHeader(
                            title: 'Paramètres de prévision',
                            subtitle: 'Classe, matière et date concernée',
                          ),
                          const SizedBox(height: 16),
                          AppDropdown<SchoolClass>(
                            label: 'Classe',
                            icon: Icons.class_outlined,
                            value: _selectedClass,
                            hint: 'Sélectionner une classe',
                            items: _classes.map((c) {
                              return DropdownMenuItem<SchoolClass>(
                                value: c,
                                child: Text('${c.name} (${c.level})'),
                              );
                            }).toList(),
                            onChanged: _onClassSelected,
                          ),
                          const SizedBox(height: 12),
                          AppDropdown<ClassMatiereInfo>(
                            label: 'Matière',
                            icon: Icons.menu_book_outlined,
                            value: _selectedMatiere,
                            hint: 'Sélectionner une matière',
                            items: _matieres.map((m) {
                              return DropdownMenuItem<ClassMatiereInfo>(
                                value: m,
                                child: Text('${m.intMat} - ${m.description}'),
                              );
                            }).toList(),
                            onChanged: _onMatiereSelected,
                          ),
                          const SizedBox(height: 12),
                          InkWell(
                            onTap: _pickDate,
                            borderRadius: BorderRadius.circular(10),
                            child: InputDecorator(
                              decoration: const InputDecoration(
                                labelText: 'Date concernée',
                                prefixIcon: Icon(Icons.calendar_today_outlined),
                              ),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    _formattedDate,
                                    style: const TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w600,
                                      color: AppColors.ink,
                                    ),
                                  ),
                                  const Icon(
                                    Icons.arrow_drop_down,
                                    color: AppColors.inkSoft,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  if (_selectedClass != null && _selectedMatiere != null)
                    Card(
                      color: AppColors.blueSoft,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                        child: Column(
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                _buildInfoItem('Classe', _selectedClass!.name, Icons.class_outlined),
                                _buildInfoItem(
                                  'Département',
                                  _selectedClass!.departmentName ?? 'TI',
                                  Icons.business_outlined,
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            const Divider(),
                            const SizedBox(height: 12),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                _buildInfoItem('Matière', _selectedMatiere!.intMat, Icons.book_outlined),
                                _buildInfoItem('CHSM', '${_selectedMatiere!.chsm} h', Icons.timer_outlined),
                                _buildInfoItem('Date', _formattedDate, Icons.today_outlined),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  const SizedBox(height: 20),
                  AppSectionHeader(
                    title: 'Étudiants de la classe',
                    subtitle: '${_students.length} étudiant(s) — saisir le NHA',
                  ),
                  const SizedBox(height: 10),
                  if (_isLoadingDetails)
                    const Padding(
                      padding: EdgeInsets.all(32),
                      child: Center(child: CircularProgressIndicator()),
                    )
                  else if (_students.isEmpty)
                    const Card(
                      child: AppEmptyState(
                        icon: Icons.group_off_outlined,
                        title: 'Aucun étudiant',
                        message: 'Cette classe ne contient aucun étudiant inscrit.',
                      ),
                    )
                  else
                    Card(
                      clipBehavior: Clip.antiAlias,
                      child: Column(
                        children: [
                          Container(
                            color: AppColors.blueSoft,
                            padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
                            child: const Row(
                              children: [
                                Expanded(
                                  flex: 2,
                                  child: Text(
                                    'Nom',
                                    style: TextStyle(
                                      fontWeight: FontWeight.w700,
                                      fontSize: 12.5,
                                      color: AppColors.inkSoft,
                                    ),
                                  ),
                                ),
                                Expanded(
                                  flex: 2,
                                  child: Text(
                                    'Prénom',
                                    style: TextStyle(
                                      fontWeight: FontWeight.w700,
                                      fontSize: 12.5,
                                      color: AppColors.inkSoft,
                                    ),
                                  ),
                                ),
                                Expanded(
                                  flex: 2,
                                  child: Text(
                                    'NHA (heures)',
                                    textAlign: TextAlign.right,
                                    style: TextStyle(
                                      fontWeight: FontWeight.w700,
                                      fontSize: 12.5,
                                      color: AppColors.inkSoft,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          ListView.separated(
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            itemCount: _students.length,
                            separatorBuilder: (_, __) => const Divider(height: 1),
                            itemBuilder: (context, index) {
                              final student = _students[index];
                              final controller = _nhaControllers[student.id!];

                              return Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                                child: Row(
                                  children: [
                                    Expanded(
                                      flex: 2,
                                      child: Text(
                                        student.lastName.isNotEmpty
                                            ? student.lastName
                                            : student.firstName,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w500,
                                          color: AppColors.ink,
                                        ),
                                      ),
                                    ),
                                    Expanded(
                                      flex: 2,
                                      child: Text(
                                        student.firstName,
                                        style: const TextStyle(color: AppColors.ink),
                                      ),
                                    ),
                                    Expanded(
                                      flex: 2,
                                      child: Align(
                                        alignment: Alignment.centerRight,
                                        child: SizedBox(
                                          width: 90,
                                          height: 40,
                                          child: TextField(
                                            controller: controller,
                                            keyboardType: const TextInputType.numberWithOptions(
                                              decimal: true,
                                            ),
                                            textAlign: TextAlign.center,
                                            decoration: InputDecoration(
                                              contentPadding:
                                                  const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                              border: OutlineInputBorder(
                                                borderRadius: BorderRadius.circular(8),
                                              ),
                                              suffixText: 'h',
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            },
                          ),
                        ],
                      ),
                    ),
                  const SizedBox(height: 24),
                  ElevatedButton.icon(
                    onPressed: _isSaving ? null : _saveAbsences,
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                    ),
                    icon: _isSaving
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              color: AppColors.white,
                              strokeWidth: 2,
                            ),
                          )
                        : const Icon(Icons.save_outlined),
                    label: Text(
                      _isSaving ? 'Enregistrement en cours...' : 'Enregistrer les absences',
                    ),
                  ),
                  const SizedBox(height: 32),
                ],
              ),
            ),
    );
  }

  Widget _buildInfoItem(String label, String value, IconData icon) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 16, color: AppColors.primary),
        const SizedBox(width: 6),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: const TextStyle(fontSize: 11, color: AppColors.inkSoft)),
            Text(
              value,
              style: const TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w600,
                color: AppColors.ink,
              ),
            ),
          ],
        ),
      ],
    );
  }
}
