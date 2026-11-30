import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/experience.dart';
import '../services/api_client.dart';
import '../widgets/auth_guard.dart';
import 'experience_form.dart';

class ExperienceDetailPage extends StatefulWidget {
  const ExperienceDetailPage({required this.id, this.onUpdated, super.key});

  final String id;
  final VoidCallback? onUpdated;

  @override
  State<ExperienceDetailPage> createState() => _ExperienceDetailPageState();
}

class _ExperienceDetailPageState extends State<ExperienceDetailPage> {
  late Future<Experience> _experience;
  bool _openingEditor = false;

  @override
  void initState() {
    super.initState();
    _experience = context.read<ApiClient>().getExperience(widget.id);
  }

  void _reload() {
    setState(() {
      _experience = context.read<ApiClient>().getExperience(widget.id);
    });
  }

  Future<void> _edit(Experience experience) async {
    if (_openingEditor) return;
    setState(() => _openingEditor = true);

    try {
      final allowed = await ensureLoggedIn(context);
      if (!mounted || !allowed) return;

      final saved = await Navigator.of(context).push<bool>(
        MaterialPageRoute<bool>(
          builder: (_) => ExperienceFormPage(experience: experience),
        ),
      );
      if (!mounted || saved != true) return;

      widget.onUpdated?.call();
      _reload();
    } finally {
      if (mounted) setState(() => _openingEditor = false);
    }
  }

  Widget _body(AsyncSnapshot<Experience> snapshot) {
    if (snapshot.connectionState != ConnectionState.done) {
      return const Center(child: CircularProgressIndicator());
    }

    final experience = snapshot.data;
    if (experience != null) {
      return _ExperienceDetails(experience: experience, id: widget.id);
    }

    final error = snapshot.error;
    final message = error is ApiException
        ? 'Gagal memuat detail pengalaman (HTTP ${error.statusCode}).'
        : 'Gagal memuat detail pengalaman.';
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(message, textAlign: TextAlign.center),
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

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Experience>(
      future: _experience,
      builder: (context, snapshot) {
        final experience = snapshot.connectionState == ConnectionState.done
            ? snapshot.data
            : null;
        return Scaffold(
          appBar: AppBar(
            title: const Text('Detail Pengalaman'),
            actions: [
              if (experience != null)
                IconButton(
                  tooltip: 'Edit Pengalaman',
                  onPressed: _openingEditor ? null : () => _edit(experience),
                  icon: const Icon(Icons.edit_outlined),
                ),
            ],
          ),
          body: _body(snapshot),
        );
      },
    );
  }
}

class _ExperienceDetails extends StatelessWidget {
  const _ExperienceDetails({required this.experience, required this.id});

  final Experience experience;
  final String id;

  String _formatDate(BuildContext context, DateTime? value) {
    if (value == null) return 'Belum tersedia';
    final local = value.toLocal();
    final format = MaterialLocalizations.of(context);
    final time = format.formatTimeOfDay(
      TimeOfDay.fromDateTime(local),
      alwaysUse24HourFormat: MediaQuery.alwaysUse24HourFormatOf(context),
    );
    return '${format.formatShortDate(local)}, $time';
  }

  @override
  Widget build(BuildContext context) {
    final category = experience.category.label;
    final categoryDisplay = experience.categoryDisplay.trim();
    final thumbnail = experience.thumbnail?.trim() ?? '';

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(
          experience.title,
          style: Theme.of(context).textTheme.headlineMedium,
        ),
        const SizedBox(height: 16),
        if (thumbnail.isNotEmpty) ...[
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: Image.network(
              thumbnail,
              width: double.infinity,
              height: 200,
              fit: BoxFit.cover,
              errorBuilder: (context, error, stackTrace) => const Text(
                'Gambar tidak dapat dimuat.',
                textAlign: TextAlign.center,
              ),
            ),
          ),
          const SizedBox(height: 16),
        ],
        _DetailField(label: 'Deskripsi', value: experience.description),
        _DetailField(
          label: 'Kategori',
          value: categoryDisplay.isEmpty || categoryDisplay == category
              ? category
              : '$category ($categoryDisplay)',
        ),
        _DetailField(
          label: 'Mulai',
          value: _formatDate(context, experience.startedAt),
        ),
        _DetailField(
          label: 'Selesai',
          value: _formatDate(context, experience.endedAt),
        ),
        _DetailField(
          label: 'Status',
          value: experience.isOngoing ? 'Sedang berlangsung' : 'Selesai',
        ),
        _DetailField(label: 'Jumlah Bintang', value: '${experience.starCount}'),
        _DetailField(
          label: 'Ditandai Bintang oleh Pengguna',
          value: experience.isStarred ? 'Ya' : 'Tidak',
        ),
        _DetailField(
          label: 'Dibintangi Oleh',
          value: experience.starredByNames.isEmpty
              ? 'Belum ada'
              : experience.starredByNames.join(', '),
        ),
        _DetailField(
          label: 'URL Gambar',
          value: thumbnail.isEmpty ? 'Tidak ada gambar' : thumbnail,
        ),
        _DetailField(label: 'ID Pengalaman', value: experience.id ?? id),
      ],
    );
  }
}

class _DetailField extends StatelessWidget {
  const _DetailField({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(fontWeight: FontWeight.bold)),
          SelectableText(value),
        ],
      ),
    );
  }
}
