import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/experience.dart';
import '../services/api_client.dart';
import '../services/auth_state.dart';
import '../widgets/auth_guard.dart';

class ExperienceFormPage extends StatefulWidget {
  const ExperienceFormPage({super.key, this.experience});

  final Experience? experience;

  @override
  State<ExperienceFormPage> createState() => _ExperienceFormPageState();
}

class _ExperienceFormPageState extends State<ExperienceFormPage> {
  final _formKey = GlobalKey<FormState>();
  late final _title = TextEditingController(text: widget.experience?.title);
  late final _description = TextEditingController(
    text: widget.experience?.description,
  );
  late final _thumbnail = TextEditingController(
    text: widget.experience?.thumbnail,
  );
  late ExperienceCategory? _category = widget.experience?.category;
  late DateTime? _endedAt = widget.experience?.endedAt;
  bool _isSubmitting = false;

  @override
  void dispose() {
    _title.dispose();
    _description.dispose();
    _thumbnail.dispose();
    super.dispose();
  }

  String? _validateTitle(String? value) {
    final title = value?.trim() ?? '';
    if (title.isEmpty) return 'Nama kegiatan wajib diisi.';
    if (title.runes.length > 255) return 'Nama kegiatan maksimal 255 karakter.';
    return null;
  }

  String? _validateThumbnail(String? value) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) return null;
    if (text.runes.length > 200) return 'URL gambar maksimal 200 karakter.';

    final url = Uri.tryParse(text);
    const schemes = {'http', 'https', 'ftp', 'ftps'};
    if (url == null || !schemes.contains(url.scheme) || url.host.isEmpty) {
      return 'Masukkan URL gambar lengkap, misalnya https://example.com/gambar.png.';
    }
    return null;
  }

  Future<void> _pickEndDate() async {
    final initial = _endedAt?.toLocal() ?? DateTime.now();
    final date = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(1),
      lastDate: DateTime(9999, 12, 31),
    );
    if (date == null || !mounted) return;

    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(initial),
    );
    if (time == null || !mounted) return;
    setState(() {
      _endedAt = DateTime(
        date.year,
        date.month,
        date.day,
        time.hour,
        time.minute,
      );
    });
  }

  Future<void> _submit() async {
    if (_isSubmitting || !_formKey.currentState!.validate()) return;

    setState(() => _isSubmitting = true);
    try {
      final allowed = await ensureLoggedIn(context);
      if (!allowed || !mounted) return;
      final token = context.read<AuthState>().token;
      final category = _category;
      if (token == null || category == null) return;

      final thumbnail = _thumbnail.text.trim();
      final draft = Experience(
        title: _title.text.trim(),
        description: _description.text.trim(),
        category: category,
        thumbnail: thumbnail.isEmpty ? null : thumbnail,
        endedAt: _endedAt,
      );
      final apiClient = context.read<ApiClient>();
      final id = widget.experience?.id;
      final saved = id == null
          ? await apiClient.createExperience(draft, token: token)
          : await apiClient.updateExperience(id, draft, token: token);
      if (!mounted) return;
      setState(() => _isSubmitting = false);

      await showDialog<void>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('Pengalaman berhasil disimpan'),
          content: Text('Perubahan untuk "${saved.title}" sudah tersimpan.'),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('OK'),
            ),
          ],
        ),
      );
      if (mounted) Navigator.of(context).pop(true);
    } on ApiException catch (error) {
      if (!mounted) return;
      if (error.statusCode == 401) {
        await context.read<AuthState>().logout();
        if (!mounted) return;
        _showError('Sesi berakhir. Silakan login ulang.');
        await ensureLoggedIn(context);
      } else if (error.statusCode == 403) {
        _showError(
          'Akun ini tidak memiliki izin menyimpan pengalaman (HTTP 403).',
        );
      } else {
        _showError('Gagal menyimpan pengalaman (HTTP ${error.statusCode}).');
      }
    } on Exception {
      if (mounted) _showError('Tidak dapat terhubung ke server.');
    } finally {
      if (mounted && _isSubmitting) setState(() => _isSubmitting = false);
    }
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final endedAt = _endedAt?.toLocal();
    final localizations = MaterialLocalizations.of(context);
    final endLabel = endedAt == null
        ? 'Tanggal Selesai (Opsional)'
        : '${localizations.formatMediumDate(endedAt)} ${localizations.formatTimeOfDay(TimeOfDay.fromDateTime(endedAt))}';

    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.experience == null ? 'Tambah Pengalaman' : 'Edit Pengalaman',
        ),
      ),
      body: SafeArea(
        top: false,
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              TextFormField(
                controller: _title,
                enabled: !_isSubmitting,
                decoration: const InputDecoration(
                  labelText: 'Nama Kegiatan',
                  border: OutlineInputBorder(),
                ),
                validator: _validateTitle,
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<ExperienceCategory>(
                initialValue: _category,
                isExpanded: true,
                decoration: const InputDecoration(
                  labelText: 'Kategori',
                  border: OutlineInputBorder(),
                ),
                items: [
                  for (final category in ExperienceCategory.values)
                    DropdownMenuItem(
                      value: category,
                      child: Text(category.label),
                    ),
                ],
                onChanged: _isSubmitting
                    ? null
                    : (value) => setState(() => _category = value),
                validator: (value) => value == null ? 'Pilih kategori.' : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _description,
                enabled: !_isSubmitting,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'Deskripsi Pengalaman',
                  border: OutlineInputBorder(),
                ),
                validator: (value) => value == null || value.trim().isEmpty
                    ? 'Deskripsi wajib diisi.'
                    : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _thumbnail,
                enabled: !_isSubmitting,
                keyboardType: TextInputType.url,
                decoration: const InputDecoration(
                  labelText: 'URL Gambar (Opsional)',
                  border: OutlineInputBorder(),
                ),
                validator: _validateThumbnail,
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _isSubmitting ? null : _pickEndDate,
                      icon: const Icon(Icons.event),
                      label: Text(endLabel),
                    ),
                  ),
                  if (endedAt != null)
                    IconButton(
                      tooltip: 'Hapus tanggal selesai',
                      onPressed: _isSubmitting
                          ? null
                          : () => setState(() => _endedAt = null),
                      icon: const Icon(Icons.clear),
                    ),
                ],
              ),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: _isSubmitting ? null : _submit,
                child: _isSubmitting
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text('Simpan'),
              ),
              const SizedBox(height: 24),
              Text(
                'Preview Pengalaman',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              ListenableBuilder(
                listenable: Listenable.merge([_title, _description]),
                builder: (context, _) => Card(
                  child: ListTile(
                    title: Text(
                      _title.text.trim().isEmpty
                          ? 'Nama kegiatan belum diisi'
                          : _title.text,
                    ),
                    subtitle: Text(
                      'Kategori: ${_category?.label ?? 'Belum dipilih'}\n'
                      '${_description.text}',
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
