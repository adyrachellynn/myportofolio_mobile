import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:myportofolio_mobile/models/education.dart';
import 'package:myportofolio_mobile/services/api_client.dart';
import 'package:myportofolio_mobile/services/auth_state.dart';
import 'package:myportofolio_mobile/widgets/auth_guard.dart';
import 'package:myportofolio_mobile/screens/education_list_screen.dart';
import 'package:myportofolio_mobile/widgets/left_drawer.dart';

class EducationFormPage extends StatefulWidget {
  const EducationFormPage({super.key});

  @override
  State<EducationFormPage> createState() => _EducationFormPageState();
}

class _EducationFormPageState extends State<EducationFormPage> {
  final _formKey = GlobalKey<FormState>();
  String _title = '';
  String _institution = '';
  String _description = '';
  String _category = 'Formal Education';
  String _year = '';
  String _imageUrl = '';
  bool _isSubmitting = false;

  final List<String> _categories = [
    'Formal Education',
    'Certification',
    'Online Course',
  ];

  void _message(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _submit() async {
    if (_isSubmitting || !_formKey.currentState!.validate()) return;
    setState(() => _isSubmitting = true);
    try {
      if (!await ensureLoggedIn(context) || !mounted) return;
      final auth = context.read<AuthState>();
      final saved = await context.read<ApiClient>().createEducation(
        Education(
          title: _title.trim(),
          institution: _institution.trim(),
          year: _year.trim(),
          category: {
            'Formal Education': 'formal',
            'Certification': 'cert',
            'Online Course': 'course',
          }[_category]!,
          description: _description.trim(),
          imageUrl: _imageUrl.trim().isEmpty ? null : _imageUrl.trim(),
        ),
        token: auth.token!,
      );
      if (!mounted) return;
      // Stop the network indicator before showing the modal confirmation.
      setState(() => _isSubmitting = false);
      await showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (context) => AlertDialog(
          title: const Text('Education berhasil ditambahkan!'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Nama Gelar / Sertifikasi: ${saved.title}'),
                Text('Institusi / Penyelenggara: ${saved.institution}'),
                Text('Tahun / Periode: ${saved.year}'),
                Text('Kategori: ${saved.categoryDisplay ?? _category}'),
                Text('Deskripsi: ${saved.description}'),
                Text('URL Gambar / Logo Institusi: ${saved.imageUrl ?? ''}'),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('OK'),
            ),
          ],
        ),
      );
      if (!mounted) return;
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (context) => const EducationListScreen()),
      );
    } on ApiException catch (error) {
      if (!mounted) return;
      if (error.statusCode == 401) {
        context.read<AuthState>().clearSession();
        _message(
          'Sesi berakhir. Silakan login ulang lalu tekan Simpan kembali.',
        );
        await ensureLoggedIn(context);
      } else if (error.statusCode == 403) {
        _message(
          'Akun ini tidak punya izin menambahkan Education. Gunakan akun superuser.',
        );
      } else {
        _message(
          'Education belum tersimpan (${error.statusCode}). Periksa isian lalu coba lagi.',
        );
      }
    } on Exception {
      if (mounted) {
        _message(
          'Tidak dapat menyimpan Education. Periksa koneksi lalu coba lagi.',
        );
      }
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Center(child: Text('Add Education Form')),
        backgroundColor: Colors.indigo,
        foregroundColor: Colors.white,
      ),
      drawer: const LeftDrawer(),
      body: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.all(8.0),
                child: TextFormField(
                  enabled: !_isSubmitting,
                  decoration: InputDecoration(
                    hintText: 'Nama Gelar / Sertifikasi',
                    labelText: 'Nama Gelar / Sertifikasi',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(5.0),
                    ),
                  ),
                  onChanged: (value) {
                    setState(() {
                      _title = value;
                    });
                  },
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Nama gelar / sertifikasi tidak boleh kosong!';
                    }
                    if (value.runes.length > 255) {
                      return 'Nama gelar / sertifikasi maksimal 255 karakter!';
                    }
                    return null;
                  },
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(8.0),
                child: TextFormField(
                  enabled: !_isSubmitting,
                  decoration: InputDecoration(
                    hintText: 'Institusi / Penyelenggara',
                    labelText: 'Institusi / Penyelenggara',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(5.0),
                    ),
                  ),
                  onChanged: (value) {
                    setState(() {
                      _institution = value;
                    });
                  },
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Institusi / penyelenggara tidak boleh kosong!';
                    }
                    if (value.runes.length > 255) {
                      return 'Institusi / penyelenggara maksimal 255 karakter!';
                    }
                    return null;
                  },
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(8.0),
                child: DropdownButtonFormField<String>(
                  decoration: InputDecoration(
                    labelText: 'Kategori',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(5.0),
                    ),
                  ),
                  initialValue: 'Formal Education',
                  items: _categories.map((category) {
                    return DropdownMenuItem(
                      value: category,
                      child: Text(category),
                    );
                  }).toList(),
                  onChanged: _isSubmitting
                      ? null
                      : (newValue) {
                          setState(() {
                            _category = newValue!;
                          });
                        },
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(8.0),
                child: TextFormField(
                  enabled: !_isSubmitting,
                  decoration: InputDecoration(
                    hintText: '2025 - Sekarang',
                    labelText: 'Tahun / Periode',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(5.0),
                    ),
                  ),
                  onChanged: (value) {
                    setState(() {
                      _year = value;
                    });
                  },
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Tahun / periode tidak boleh kosong!';
                    }
                    if (value.runes.length > 50) {
                      return 'Tahun / periode maksimal 50 karakter!';
                    }
                    return null;
                  },
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(8.0),
                child: TextFormField(
                  enabled: !_isSubmitting,
                  maxLines: 5,
                  decoration: InputDecoration(
                    hintText: 'Deskripsi',
                    labelText: 'Deskripsi',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(5.0),
                    ),
                  ),
                  onChanged: (value) {
                    setState(() {
                      _description = value;
                    });
                  },
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(8.0),
                child: TextFormField(
                  enabled: !_isSubmitting,
                  decoration: InputDecoration(
                    hintText: 'https://... (opsional)',
                    labelText: 'URL Gambar / Logo Institusi',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(5.0),
                    ),
                  ),
                  onChanged: (value) {
                    setState(() {
                      _imageUrl = value;
                    });
                  },
                  validator: (value) {
                    final url = value?.trim() ?? '';
                    if (url.isEmpty) return null;
                    final uri = Uri.tryParse(url);
                    if (url.runes.length > 200) {
                      return 'URL gambar maksimal 200 karakter!';
                    }
                    if (uri == null ||
                        (uri.scheme != 'http' && uri.scheme != 'https') ||
                        !uri.hasAuthority ||
                        uri.host.isEmpty ||
                        uri.port > 65535 ||
                        RegExp(r'\s').hasMatch(url) ||
                        (!uri.host.contains(':') &&
                            !uri.host
                                .split('.')
                                .every(
                                  (label) => RegExp(
                                    r'^[a-zA-Z0-9](?:[a-zA-Z0-9-]{0,61}[a-zA-Z0-9])?$',
                                  ).hasMatch(label),
                                ))) {
                      return 'Masukkan URL http atau https yang valid!';
                    }
                    return null;
                  },
                ),
              ),
              Align(
                alignment: Alignment.bottomCenter,
                child: Padding(
                  padding: const EdgeInsets.all(8.0),
                  child: ElevatedButton(
                    style: ButtonStyle(
                      backgroundColor: WidgetStateProperty.all(Colors.indigo),
                    ),
                    onPressed: _isSubmitting ? null : _submit,
                    child: _isSubmitting
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Text(
                            'Simpan',
                            style: TextStyle(color: Colors.white),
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
