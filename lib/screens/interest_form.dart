import 'package:material_ui/material_ui.dart';
import 'package:myportofolio_mobile/models/interest.dart';
import 'package:myportofolio_mobile/services/api_client.dart';
import 'package:myportofolio_mobile/services/auth_state.dart';
import 'package:myportofolio_mobile/widgets/auth_guard.dart';
import 'package:myportofolio_mobile/widgets/left_drawer.dart';
import 'package:provider/provider.dart';

/// Authenticated form screen to create (`POST`) or update (`PATCH`) an [Interest].
class InterestFormPage extends StatefulWidget {
  const InterestFormPage({this.existingInterest, super.key});

  final Interest? existingInterest;

  @override
  State<InterestFormPage> createState() => _InterestFormPageState();
}

class _InterestFormPageState extends State<InterestFormPage> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _titleController;
  late final TextEditingController _skillController;
  late final TextEditingController _imageController;

  bool _isSubmitting = false;

  bool get _isEditing => widget.existingInterest != null;

  @override
  void initState() {
    super.initState();
    final existing = widget.existingInterest;
    _titleController = TextEditingController(text: existing?.title ?? '');
    _skillController = TextEditingController(text: existing?.skill ?? '');
    _imageController = TextEditingController(text: existing?.image ?? '');
  }

  @override
  void dispose() {
    _titleController.dispose();
    _skillController.dispose();
    _imageController.dispose();
    super.dispose();
  }

  bool _isValidUrl(String value) {
    final uri = Uri.tryParse(value.trim());
    return uri != null &&
        (uri.isScheme('http') || uri.isScheme('https')) &&
        uri.host.isNotEmpty;
  }

  void _resetForm() {
    _formKey.currentState?.reset();
    _titleController.clear();
    _skillController.clear();
    _imageController.clear();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    final loggedIn = await ensureLoggedIn(context);
    if (!loggedIn || !mounted) return;

    final authState = context.read<AuthState>();
    final token = authState.token;
    if (token == null) return;

    setState(() {
      _isSubmitting = true;
    });

    final payload = Interest(
      title: _titleController.text.trim(),
      skill: _skillController.text.trim(),
      image: _imageController.text.trim(),
    );

    try {
      final apiClient = context.read<ApiClient>();
      final Interest saved;
      if (_isEditing && widget.existingInterest?.id != null) {
        saved = await apiClient.updateInterest(
          widget.existingInterest!.id!,
          payload,
          token: token,
        );
      } else {
        saved = await apiClient.createInterest(payload, token: token);
      }

      if (!mounted) return;

      await showDialog<void>(
        context: context,
        builder: (dialogContext) {
          return AlertDialog(
            title: Text(
              _isEditing
                  ? 'Interest berhasil diperbarui!'
                  : 'Interest berhasil ditambahkan!',
            ),
            content: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Bidang / Topik: ${saved.title}'),
                  Text('Skill Terkait: ${saved.skill}'),
                  Text('Image URL: ${saved.image.isEmpty ? '-' : saved.image}'),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext),
                child: const Text('OK'),
              ),
            ],
          );
        },
      );

      if (!mounted) return;
      if (_isEditing) {
        Navigator.pop(context, saved);
      } else if (Navigator.canPop(context)) {
        Navigator.pop(context, true);
      } else {
        _resetForm();
      }
    } on ApiException catch (e) {
      if (!mounted) return;
      if (e.statusCode == 401) {
        await authState.logout();
        if (!mounted) return;
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            const SnackBar(
              content: Text('Sesi berakhir (401). Silakan login kembali.'),
            ),
          );
        await ensureLoggedIn(context);
      } else if (e.statusCode == 403) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            const SnackBar(
              content: Text(
                'Akses ditolak (403). Akun ini tidak memiliki izin.',
              ),
            ),
          );
      } else {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              content: Text('Gagal menyimpan interest (HTTP ${e.statusCode}).'),
            ),
          );
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(content: Text('Terjadi kesalahan jaringan: $e')),
        );
    } finally {
      if (mounted) {
        setState(() {
          _isSubmitting = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final primaryColor = Theme.of(context).colorScheme.primary;

    return Scaffold(
      appBar: AppBar(
        title: Center(
          child: Text(
            _isEditing ? 'Edit Interest Form' : 'Add Interest Form',
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        backgroundColor: primaryColor,
        foregroundColor: Colors.white,
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      drawer: _isEditing ? null : const LeftDrawer(),
      body: Form(
        key: _formKey,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // === Title (Bidang / Topik Minat) ===
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8.0),
                child: TextFormField(
                  controller: _titleController,
                  decoration: InputDecoration(
                    hintText: 'Contoh: Backend Development',
                    labelText: 'Bidang / Topik Minat',
                    prefixIcon: const Icon(Icons.interests),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8.0),
                    ),
                  ),
                  validator: (String? value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Bidang / topik minat tidak boleh kosong!';
                    }
                    if (value.trim().length > 255) {
                      return 'Bidang / topik minat maksimal 255 karakter!';
                    }
                    return null;
                  },
                ),
              ),

              // === Skill (Teknologi / Skill Terkait) ===
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8.0),
                child: TextFormField(
                  controller: _skillController,
                  decoration: InputDecoration(
                    hintText: 'Contoh: Django, Flutter, PostgreSQL',
                    labelText: 'Teknologi / Skill Terkait',
                    prefixIcon: const Icon(Icons.code),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8.0),
                    ),
                  ),
                  validator: (String? value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Teknologi / skill terkait tidak boleh kosong!';
                    }
                    if (value.trim().length > 255) {
                      return 'Teknologi / skill terkait maksimal 255 karakter!';
                    }
                    return null;
                  },
                ),
              ),

              // === Image URL (Opsional) ===
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8.0),
                child: TextFormField(
                  controller: _imageController,
                  keyboardType: TextInputType.url,
                  decoration: InputDecoration(
                    hintText: 'https://example.com/icon.png (opsional)',
                    labelText: 'URL Gambar / Ikon (Opsional)',
                    prefixIcon: const Icon(Icons.image),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8.0),
                    ),
                  ),
                  validator: (String? value) {
                    if (value == null || value.trim().isEmpty) {
                      return null;
                    }
                    if (!_isValidUrl(value)) {
                      return 'URL harus diawali http:// atau https:// yang valid!';
                    }
                    return null;
                  },
                ),
              ),

              const SizedBox(height: 16.0),

              // === Tombol Simpan ===
              Align(
                alignment: Alignment.bottomCenter,
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 16.0),
                  child: SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      style: ButtonStyle(
                        backgroundColor: WidgetStateProperty.all(primaryColor),
                        padding: WidgetStateProperty.all(
                          const EdgeInsets.symmetric(vertical: 14.0),
                        ),
                      ),
                      onPressed: _isSubmitting ? null : _submit,
                      child: _isSubmitting
                          ? const SizedBox(
                              height: 20,
                              width: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : Text(
                              _isEditing ? 'Perbarui' : 'Save',
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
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
