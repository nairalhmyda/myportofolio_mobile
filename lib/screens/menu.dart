import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/item_homepage.dart';
import '../services/auth_state.dart';
import '../widgets/auth_guard.dart';
import '../widgets/info_card.dart';
import '../widgets/left_drawer.dart';
import '../widgets/project_card.dart';
import 'experience_form.dart';
import 'experience_list_page.dart';
import 'project_form.dart';
import 'project_list_page.dart';

class MyHomePage extends StatelessWidget {
  const MyHomePage({super.key});

  final String npm = "2506532233";
  final String nama = "Naira Al Humayda";
  final String kelas = "PBP E";

  Future<void> _open(BuildContext context, MenuAction action) async {
    switch (action) {
      case MenuAction.viewProjects:
        await Navigator.of(context).push<void>(
          MaterialPageRoute(builder: (_) => const ProjectListPage()),
        );
      case MenuAction.addProject:
        final allowed = await ensureLoggedIn(context);
        if (!context.mounted || !allowed) return;
        await Navigator.of(context).push<bool>(
          MaterialPageRoute(builder: (_) => const ProjectFormPage()),
        );
      case MenuAction.viewExperiences:
        await Navigator.of(context).push<void>(
          MaterialPageRoute(builder: (_) => const ExperienceListPage()),
        );
      case MenuAction.addExperience:
        final allowed = await ensureLoggedIn(context);
        if (!context.mounted || !allowed) return;
        final saved = await Navigator.of(context).push<bool>(
          MaterialPageRoute(builder: (_) => const ExperienceFormPage()),
        );
        if (saved == true && context.mounted) {
          await Navigator.of(context).push<void>(
            MaterialPageRoute(builder: (_) => const ExperienceListPage()),
          );
        }
      case MenuAction.login:
        await ensureLoggedIn(context);
      case MenuAction.logout:
        await context.read<AuthState>().logout();
        if (!context.mounted) return;
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(const SnackBar(content: Text('Kamu telah logout.')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final isLoggedIn = context.watch<AuthState>().isLoggedIn;
    final columns = MediaQuery.sizeOf(context).width < 440 ? 2 : 3;
    final menuCardHeight = 66.0 + MediaQuery.textScalerOf(context).scale(60);
    final items = [
      const ItemHomepage(
        'Lihat Proyek',
        Icons.folder,
        Color(0xFF1D4ED8),
        MenuAction.viewProjects,
      ),
      const ItemHomepage(
        'Tambah Proyek',
        Icons.add_circle,
        Color(0xFF166534),
        MenuAction.addProject,
      ),
      const ItemHomepage(
        'Lihat Pengalaman',
        Icons.work_outline,
        Colors.deepPurple,
        MenuAction.viewExperiences,
      ),
      const ItemHomepage(
        'Tambah Pengalaman',
        Icons.add_circle_outline,
        Color(0xFF5B21B6),
        MenuAction.addExperience,
      ),
      if (isLoggedIn)
        const ItemHomepage(
          'Logout',
          Icons.logout,
          Color(0xFFB91C1C),
          MenuAction.logout,
        )
      else
        const ItemHomepage(
          'Login',
          Icons.login,
          Color(0xFF475569),
          MenuAction.login,
        ),
    ];

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'MyPortfolio',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        backgroundColor: Theme.of(context).colorScheme.primary,
      ),
      drawer: const LeftDrawer(currentPage: DrawerDestination.home),
      body: SafeArea(
        top: false,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Row(
              children: [
                Expanded(
                  child: InfoCard(title: 'NPM', content: npm),
                ),
                Expanded(
                  child: InfoCard(title: 'Name', content: nama),
                ),
                Expanded(
                  child: InfoCard(title: 'Class', content: kelas),
                ),
              ],
            ),
            const SizedBox(height: 32),
            const Text(
              'Selamat datang di MyPortfolio Mobile!',
              textAlign: TextAlign.center,
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
            ),
            GridView(
              primary: false,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              padding: const EdgeInsets.all(20),
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: columns,
                crossAxisSpacing: 10,
                mainAxisSpacing: 10,
                mainAxisExtent: menuCardHeight,
              ),
              children: [
                for (final item in items)
                  ItemCard(item, onPressed: () => _open(context, item.action)),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
