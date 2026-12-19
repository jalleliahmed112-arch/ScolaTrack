import 'package:flutter/material.dart';
import 'app_theme.dart';
import 'user.dart';

class DashboardPage extends StatelessWidget {
  const DashboardPage({super.key});

  @override
  Widget build(BuildContext context) {
    final user = ModalRoute.of(context)?.settings.arguments as User?;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Tableau de bord'),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            tooltip: 'Déconnexion',
            onPressed: () => Navigator.pushReplacementNamed(context, '/login'),
          ),
        ],
      ),
      drawer: _buildDrawer(context, user),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _buildWelcomeBanner(user),
          const SizedBox(height: 24),
          const AppSectionHeader(
            title: 'Accès rapide',
            subtitle: 'Modules de gestion de la scolarité',
          ),
          const SizedBox(height: 12),
          GridView.count(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisCount: 2,
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            childAspectRatio: 1.25,
            children: [
              _buildModuleCard(
                context,
                title: 'Absences',
                subtitle: 'Saisie & bilan',
                icon: Icons.event_note_outlined,
                onTap: () => Navigator.pushNamed(context, '/absences'),
              ),
              _buildModuleCard(
                context,
                title: 'Étudiants',
                subtitle: 'Liste & CRUD',
                icon: Icons.school_outlined,
                onTap: () => Navigator.pushNamed(context, '/students'),
              ),
              _buildModuleCard(
                context,
                title: 'Classes',
                subtitle: 'Sections & niveaux',
                icon: Icons.class_outlined,
                onTap: () => Navigator.pushNamed(context, '/classes'),
              ),
              _buildModuleCard(
                context,
                title: 'Départements',
                subtitle: 'TI / DSI / GE',
                icon: Icons.business_outlined,
                onTap: () => Navigator.pushNamed(context, '/departments'),
              ),
              _buildModuleCard(
                context,
                title: 'Prévision',
                subtitle: 'Absences par classe',
                icon: Icons.edit_calendar_outlined,
                onTap: () => Navigator.pushNamed(context, '/absence-prevision'),
              ),
              _buildModuleCard(
                context,
                title: 'Effectifs',
                subtitle: 'Statistiques',
                icon: Icons.bar_chart_rounded,
                onTap: () => Navigator.pushNamed(context, '/class-effectif'),
              ),
            ],
          ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }

  Widget _buildWelcomeBanner(User? user) {
    final username = user?.username ?? 'Utilisateur';
    final letter = username.trim().isEmpty ? 'U' : username.trim()[0].toUpperCase();
    final role = user?.role ?? 'N/A';

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppColors.navy, AppColors.primaryDark],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 26,
            backgroundColor: AppColors.white,
            child: Text(
              letter,
              style: const TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w700,
                color: AppColors.primary,
              ),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Bienvenue,',
                  style: TextStyle(color: Colors.white.withAlpha(180), fontSize: 13),
                ),
                Text(
                  username,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: Colors.white.withAlpha(24),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        role.toUpperCase(),
                        style: const TextStyle(
                          color: AppColors.gold,
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.6,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        user?.email ?? 'user@isetn.tn',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(color: Colors.white.withAlpha(180), fontSize: 12),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Drawer _buildDrawer(BuildContext context, User? user) {
    final username = user?.username ?? 'Utilisateur';
    final letter = username.trim().isEmpty ? 'U' : username.trim()[0].toUpperCase();

    return Drawer(
      child: SafeArea(
        child: Column(
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              color: AppColors.navy,
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 22,
                    backgroundColor: AppColors.white,
                    child: Text(
                      letter,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: AppColors.primary,
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          username,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: AppColors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          user?.email ?? 'user@isetn.tn',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(color: Colors.white.withAlpha(170), fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                children: [
                  _drawerItem(
                    context,
                    icon: Icons.dashboard_outlined,
                    label: 'Tableau de bord',
                    selected: true,
                    onTap: () => Navigator.pop(context),
                  ),
                  _drawerItem(
                    context,
                    icon: Icons.school_outlined,
                    label: 'Étudiants',
                    onTap: () {
                      Navigator.pop(context);
                      Navigator.pushNamed(context, '/students');
                    },
                  ),
                  _drawerItem(
                    context,
                    icon: Icons.class_outlined,
                    label: 'Classes',
                    onTap: () {
                      Navigator.pop(context);
                      Navigator.pushNamed(context, '/classes');
                    },
                  ),
                  _drawerItem(
                    context,
                    icon: Icons.business_outlined,
                    label: 'Départements',
                    onTap: () {
                      Navigator.pop(context);
                      Navigator.pushNamed(context, '/departments');
                    },
                  ),
                  _drawerItem(
                    context,
                    icon: Icons.event_note_outlined,
                    label: 'Absences',
                    onTap: () {
                      Navigator.pop(context);
                      Navigator.pushNamed(context, '/absences');
                    },
                  ),
                  _drawerItem(
                    context,
                    icon: Icons.edit_calendar_outlined,
                    label: 'Prévision des absences',
                    onTap: () {
                      Navigator.pop(context);
                      Navigator.pushNamed(context, '/absence-prevision');
                    },
                  ),
                  _drawerItem(
                    context,
                    icon: Icons.bar_chart_rounded,
                    label: 'Effectif des classes',
                    onTap: () {
                      Navigator.pop(context);
                      Navigator.pushNamed(context, '/class-effectif');
                    },
                  ),
                ],
              ),
            ),
            const Divider(),
            _drawerItem(
              context,
              icon: Icons.logout,
              label: 'Déconnexion',
              color: AppColors.danger,
              onTap: () {
                Navigator.pop(context);
                Navigator.pushReplacementNamed(context, '/login');
              },
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  Widget _drawerItem(
    BuildContext context, {
    required IconData icon,
    required String label,
    required VoidCallback onTap,
    bool selected = false,
    Color? color,
  }) {
    final foreground = color ?? (selected ? AppColors.primary : AppColors.ink);
    return ListTile(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      selected: selected,
      selectedTileColor: AppColors.blueSoft,
      leading: Icon(icon, color: selected ? AppColors.primary : (color ?? AppColors.inkSoft)),
      title: Text(
        label,
        style: TextStyle(
          fontSize: 14,
          fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
          color: foreground,
        ),
      ),
      onTap: onTap,
    );
  }

  Widget _buildModuleCard(
    BuildContext context, {
    required String title,
    required String subtitle,
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: AppColors.blueSoft,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, size: 22, color: AppColors.primary),
              ),
              const Spacer(),
              Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w700,
                  color: AppColors.ink,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 11.5, color: AppColors.inkSoft),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
