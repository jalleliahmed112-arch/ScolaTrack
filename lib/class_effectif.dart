import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'app_theme.dart';
import 'user.dart';

class ClassEffectifPage extends StatefulWidget {
  const ClassEffectifPage({super.key});

  @override
  State<ClassEffectifPage> createState() => _ClassEffectifPageState();
}

class _ClassEffectifPageState extends State<ClassEffectifPage> {
  List<ClassStudentStat> _classes = [];
  int _maxRealCount = 0;
  bool _isLoading = true;
  bool _isUpdating = false;

  String get _baseUrl {
    if (kIsWeb) return 'http://localhost:8080/api';
    return 'http://10.0.2.2:8080/api';
  }

  @override
  void initState() {
    super.initState();
    _loadStats();
  }

  Future<void> _loadStats() async {
    setState(() => _isLoading = true);
    try {
      final res = await http.get(Uri.parse('$_baseUrl/schoolclasses/stats/max-students'));
      if (res.statusCode == 200) {
        final data = json.decode(res.body);
        final List<dynamic> classList = data['classes'] ?? [];
        setState(() {
          _classes = classList.map((j) => ClassStudentStat.fromJson(j)).toList();
          _maxRealCount = data['maxRealCount'] ?? 0;
        });
      } else {
        _showSnackBar('Erreur lors du chargement (${res.statusCode})', isError: true);
      }
    } catch (e) {
      _showSnackBar('Erreur de connexion : $e', isError: true);
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _updateEffectif(ClassStudentStat stat) async {
    setState(() => _isUpdating = true);
    try {
      final res = await http.put(
        Uri.parse('$_baseUrl/schoolclasses/${stat.id}/update-effectif'),
      );
      if (res.statusCode == 200) {
        final data = json.decode(res.body);
        final message = data['message'] ?? 'Effectif mis à jour !';
        _showSnackBar(message);
        await _loadStats();
      } else {
        _showSnackBar('Erreur lors de la mise à jour (${res.statusCode})', isError: true);
      }
    } catch (e) {
      _showSnackBar('Erreur de connexion : $e', isError: true);
    } finally {
      if (mounted) setState(() => _isUpdating = false);
    }
  }

  Future<void> _confirmUpdate(ClassStudentStat stat) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Mettre à jour l\'effectif'),
        content: Text(
          'Voulez-vous mettre à jour l\'effectif de la classe "${stat.name}" à ${stat.realCount} étudiant(s) ?\n\n'
          'Valeur actuelle de NbrEtud : ${stat.currentNbrEtud}\n'
          'Valeur calculée via COUNT() : ${stat.realCount}',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Annuler'),
          ),
          ElevatedButton.icon(
            onPressed: () => Navigator.pop(ctx, true),
            icon: const Icon(Icons.update),
            label: const Text('Mettre à jour'),
          ),
        ],
      ),
    );
    if (confirm == true) {
      await _updateEffectif(stat);
    }
  }

  void _showSnackBar(String msg, {bool isError = false}) {
    if (!mounted) return;
    showAppSnack(context, msg, isError: isError);
  }

  @override
  Widget build(BuildContext context) {
    final maxClasses = _classes.where((c) => c.isMax).toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Effectif des classes'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'Actualiser',
            onPressed: _loadStats,
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _loadStats,
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Card(
                      color: AppColors.blueSoft,
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Row(
                          children: [
                            const CircleAvatar(
                              radius: 26,
                              backgroundColor: AppColors.navy,
                              child: Icon(
                                Icons.people_alt_outlined,
                                color: AppColors.white,
                                size: 28,
                              ),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'Effectif maximum',
                                    style: TextStyle(fontSize: 12.5, color: AppColors.inkSoft),
                                  ),
                                  Text(
                                    '$_maxRealCount étudiant(s)',
                                    style: const TextStyle(
                                      fontSize: 24,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.navy,
                                    ),
                                  ),
                                  const Text(
                                    'Calculé via COUNT() sur la table étudiants',
                                    style: TextStyle(fontSize: 11, color: AppColors.inkSoft),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    if (maxClasses.isNotEmpty) ...[
                      Row(
                        children: [
                          const Icon(Icons.emoji_events_outlined,
                              color: AppColors.gold, size: 22),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              maxClasses.length == 1
                                  ? 'Classe avec le plus grand effectif'
                                  : 'Classes ex-æquo (effectif maximal égal)',
                              style: const TextStyle(
                                fontSize: 15.5,
                                fontWeight: FontWeight.w700,
                                color: AppColors.ink,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      ...maxClasses.map((stat) => _buildMaxClassCard(stat)),
                      const SizedBox(height: 20),
                    ],
                    const AppSectionHeader(
                      title: 'Toutes les classes',
                      subtitle: 'Comparatif effectif réel / stocké',
                    ),
                    const SizedBox(height: 10),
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
                                  flex: 3,
                                  child: Text(
                                    'Classe',
                                    style: TextStyle(
                                      fontWeight: FontWeight.w700,
                                      fontSize: 12,
                                      color: AppColors.inkSoft,
                                    ),
                                  ),
                                ),
                                Expanded(
                                  flex: 2,
                                  child: Text(
                                    'Département',
                                    style: TextStyle(
                                      fontWeight: FontWeight.w700,
                                      fontSize: 12,
                                      color: AppColors.inkSoft,
                                    ),
                                  ),
                                ),
                                Expanded(
                                  flex: 2,
                                  child: Text(
                                    'COUNT()\nréel',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      fontWeight: FontWeight.w700,
                                      fontSize: 12,
                                      color: AppColors.inkSoft,
                                    ),
                                  ),
                                ),
                                Expanded(
                                  flex: 2,
                                  child: Text(
                                    'NbrEtud\nactuel',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      fontWeight: FontWeight.w700,
                                      fontSize: 12,
                                      color: AppColors.inkSoft,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (_classes.isEmpty)
                            const Padding(
                              padding: EdgeInsets.all(24),
                              child: Text(
                                'Aucune classe trouvée.',
                                style: TextStyle(color: AppColors.inkSoft),
                              ),
                            )
                          else
                            ListView.separated(
                              shrinkWrap: true,
                              physics: const NeverScrollableScrollPhysics(),
                              itemCount: _classes.length,
                              separatorBuilder: (_, __) => const Divider(height: 1),
                              itemBuilder: (context, index) {
                                final stat = _classes[index];
                                final isMax = stat.isMax && _maxRealCount > 0;
                                return Container(
                                  color: isMax ? AppColors.goldSoft : Colors.transparent,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 16,
                                    vertical: 10,
                                  ),
                                  child: Row(
                                    children: [
                                      Expanded(
                                        flex: 3,
                                        child: Row(
                                          children: [
                                            if (isMax)
                                              const Padding(
                                                padding: EdgeInsets.only(right: 4),
                                                child: Icon(
                                                  Icons.star,
                                                  size: 16,
                                                  color: AppColors.gold,
                                                ),
                                              ),
                                            Expanded(
                                              child: Text(
                                                stat.name,
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: TextStyle(
                                                  fontSize: 13.5,
                                                  fontWeight:
                                                      isMax ? FontWeight.w700 : FontWeight.w500,
                                                  color: isMax ? AppColors.navy : AppColors.ink,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      Expanded(
                                        flex: 2,
                                        child: Text(
                                          stat.departmentName,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            fontSize: 12.5,
                                            color: AppColors.inkSoft,
                                          ),
                                        ),
                                      ),
                                      Expanded(
                                        flex: 2,
                                        child: Center(
                                          child: Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 10,
                                              vertical: 4,
                                            ),
                                            decoration: BoxDecoration(
                                              color: isMax
                                                  ? AppColors.navy
                                                  : AppColors.blueSoft,
                                              borderRadius: BorderRadius.circular(20),
                                            ),
                                            child: Text(
                                              '${stat.realCount}',
                                              textAlign: TextAlign.center,
                                              style: TextStyle(
                                                fontWeight: FontWeight.w700,
                                                fontSize: 12.5,
                                                color: isMax
                                                    ? AppColors.white
                                                    : AppColors.primary,
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                      Expanded(
                                        flex: 2,
                                        child: Center(
                                          child: Text(
                                            '${stat.currentNbrEtud}',
                                            textAlign: TextAlign.center,
                                            style: TextStyle(
                                              fontSize: 13,
                                              color: stat.currentNbrEtud == stat.realCount
                                                  ? AppColors.success
                                                  : AppColors.goldDark,
                                              fontWeight: FontWeight.w600,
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
                    const SizedBox(height: 10),
                    const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                      child: Row(
                        children: [
                          Icon(Icons.info_outline, size: 14, color: AppColors.inkSoft),
                          SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              'COUNT() : nombre réel d\'étudiants (calculé depuis la table étudiants)\n'
                              'NbrEtud : valeur stockée dans la table classe (peut être désynchronisée)',
                              style: TextStyle(fontSize: 11, color: AppColors.inkSoft),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 32),
                  ],
                ),
              ),
            ),
    );
  }

  Widget _buildMaxClassCard(ClassStudentStat stat) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: const BorderSide(color: AppColors.gold, width: 1.4),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.emoji_events_outlined, color: AppColors.gold, size: 26),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    stat.name,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: AppColors.navy,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 16,
              runSpacing: 8,
              children: [
                _buildBadge('Département', stat.departmentName, Icons.business_outlined),
                _buildBadge('Niveau', stat.level, Icons.stairs_outlined),
                _buildBadge('Code', '#${stat.id}', Icons.tag),
              ],
            ),
            const Divider(height: 24),
            Row(
              children: [
                Expanded(
                  child: _buildStatBox(
                    'Effectif réel (COUNT)',
                    '${stat.realCount}',
                    AppColors.primary,
                    AppColors.blueSoft,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _buildStatBox(
                    'NbrEtud (en BD)',
                    '${stat.currentNbrEtud}',
                    stat.currentNbrEtud == stat.realCount
                        ? AppColors.success
                        : AppColors.goldDark,
                    stat.currentNbrEtud == stat.realCount
                        ? const Color(0xFFE8F5EE)
                        : AppColors.goldSoft,
                  ),
                ),
              ],
            ),
            if (stat.currentNbrEtud != stat.realCount) ...[
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                decoration: BoxDecoration(
                  color: AppColors.goldSoft,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: AppColors.gold.withAlpha(80)),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.warning_amber_rounded, color: AppColors.goldDark, size: 16),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'NbrEtud (${stat.currentNbrEtud}) est désynchronisé du compte réel (${stat.realCount})',
                        style: const TextStyle(fontSize: 12, color: AppColors.goldDark),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: _isUpdating ? null : () => _confirmUpdate(stat),
                icon: _isUpdating
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          color: AppColors.white,
                          strokeWidth: 2,
                        ),
                      )
                    : const Icon(Icons.sync),
                label: Text(
                  _isUpdating
                      ? 'Mise à jour...'
                      : 'Mettre à jour l\'effectif (→ ${stat.realCount})',
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBadge(String label, String value, IconData icon) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: AppColors.inkSoft),
        const SizedBox(width: 4),
        Text('$label : ', style: const TextStyle(fontSize: 12.5, color: AppColors.inkSoft)),
        Text(
          value,
          style: const TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w600,
            color: AppColors.ink,
          ),
        ),
      ],
    );
  }

  Widget _buildStatBox(String label, String value, Color color, Color background) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 14),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withAlpha(70)),
      ),
      child: Column(
        children: [
          Text(
            value,
            style: TextStyle(
              fontSize: 26,
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 11, color: AppColors.inkSoft),
          ),
        ],
      ),
    );
  }
}
