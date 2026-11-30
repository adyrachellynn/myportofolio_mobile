import 'package:flutter/material.dart';
import 'package:myportofolio_mobile/models/education.dart';

class EducationDetailScreen extends StatelessWidget {
  const EducationDetailScreen({super.key, required this.education});

  final Education education;

  String _display(String? value) =>
      value == null || value.trim().isEmpty ? 'Tidak tersedia' : value;

  Widget _field(String label, String? value) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: Text('$label: ${_display(value)}'),
  );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(education.title),
        backgroundColor: Theme.of(context).colorScheme.primary,
        foregroundColor: Colors.white,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _field('ID', education.id),
            _field('Nama Gelar / Sertifikasi', education.title),
            _field('Institusi / Penyelenggara', education.institution),
            _field('Tahun / Periode', education.year),
            _field('Kode Kategori', education.category),
            _field('Kategori', education.categoryDisplay),
            _field('Deskripsi', education.description),
            _field('URL Gambar / Logo Institusi', education.imageUrl),
            _field('Jumlah Bintang', education.starCount.toString()),
            _field(
              'Dibintangi oleh Anda',
              education.isStarred ? 'Ya' : 'Tidak',
            ),
            _field('Dibintangi oleh', education.starredByNames),
            if (education.imageUrl?.trim().isNotEmpty ?? false)
              Image.network(
                education.imageUrl!,
                errorBuilder: (context, error, stackTrace) =>
                    const Text('Gambar tidak dapat dimuat.'),
              ),
          ],
        ),
      ),
    );
  }
}
