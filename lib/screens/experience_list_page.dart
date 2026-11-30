import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/experience.dart';
import '../services/api_client.dart';
import '../widgets/auth_guard.dart';
import '../widgets/left_drawer.dart';
import 'experience_detail_page.dart';
import 'experience_form.dart';

class ExperienceListPage extends StatefulWidget {
  const ExperienceListPage({super.key});

  @override
  State<ExperienceListPage> createState() => _ExperienceListPageState();
}

class _ExperienceListPageState extends State<ExperienceListPage> {
  late Future<List<Experience>> _experiences;

  @override
  void initState() {
    super.initState();
    _experiences = context.read<ApiClient>().getExperiences();
  }

  Future<void> _reload() async {
    if (!mounted) return;

    final future = context.read<ApiClient>().getExperiences();
    setState(() {
      _experiences = future;
    });

    try {
      await future;
    } catch (_) {
      // FutureBuilder menampilkan kesalahan dan tombol untuk mencoba lagi.
    }
  }

  Future<void> _openCreateForm() async {
    final allowed = await ensureLoggedIn(context);
    if (!mounted || !allowed) return;

    final saved = await Navigator.of(
      context,
    ).push<bool>(MaterialPageRoute(builder: (_) => const ExperienceFormPage()));
    if (saved == true) await _reload();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Daftar Pengalaman')),
      drawer: LeftDrawer(
        currentPage: DrawerDestination.experiences,
        onExperienceChanged: _reload,
      ),
      floatingActionButton: FloatingActionButton(
        tooltip: 'Tambah Pengalaman',
        onPressed: _openCreateForm,
        child: const Icon(Icons.add),
      ),
      body: FutureBuilder<List<Experience>>(
        future: _experiences,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting &&
              !snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text(
                      'Gagal memuat daftar pengalaman.',
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 12),
                    ElevatedButton.icon(
                      onPressed: _reload,
                      icon: const Icon(Icons.refresh),
                      label: const Text('Coba Lagi'),
                    ),
                  ],
                ),
              ),
            );
          }

          final experiences = snapshot.data ?? const <Experience>[];
          return RefreshIndicator(
            onRefresh: _reload,
            child: CustomScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              slivers: [
                if (experiences.isEmpty)
                  const SliverFillRemaining(
                    hasScrollBody: false,
                    child: Center(child: Text('Belum ada pengalaman.')),
                  )
                else
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 80),
                    sliver: SliverList.builder(
                      itemCount: experiences.length,
                      itemBuilder: (context, index) {
                        final experience = experiences[index];
                        final id = experience.id;
                        final categoryDisplay = experience.categoryDisplay;
                        final category = categoryDisplay.trim().isEmpty
                            ? experience.category.label
                            : categoryDisplay;

                        return Card(
                          margin: const EdgeInsets.only(bottom: 12),
                          child: ListTile(
                            leading: const Icon(Icons.work_outline),
                            title: Text(experience.title),
                            subtitle: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(category),
                                Text(
                                  experience.description,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ],
                            ),
                            trailing: const Icon(Icons.chevron_right),
                            enabled: id != null,
                            onTap: id == null
                                ? null
                                : () => Navigator.of(context).push<void>(
                                    MaterialPageRoute(
                                      builder: (_) => ExperienceDetailPage(
                                        id: id,
                                        onUpdated: _reload,
                                      ),
                                    ),
                                  ),
                          ),
                        );
                      },
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}
