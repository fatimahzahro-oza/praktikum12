import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

const mahasiswaApi = 'http://127.0.0.1:8000/mahasiswa.php';

class MahasiswaPage extends StatefulWidget {
  const MahasiswaPage({super.key});

  @override
  State<MahasiswaPage> createState() => _MahasiswaPageState();
}

class _MahasiswaPageState extends State<MahasiswaPage> {
  List<dynamic> mahasiswa = [];
  bool loading = true;
  String? error;

  @override
  void initState() {
    super.initState();
    ambilData();
  }

  Future<void> ambilData() async {
    setState(() {
      loading = true;
      error = null;
    });

    try {
      final response = await http.get(Uri.parse(mahasiswaApi));

      if (response.statusCode != 200) {
        throw Exception('Gagal mengambil data');
      }

      final data = jsonDecode(response.body) as List;

      if (!mounted) return;
      setState(() {
        mahasiswa = data;
        loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        error = 'Gagal terhubung ke API: $e';
        loading = false;
      });
    }
  }

  void pesan(String teks) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(teks)),
    );
  }

  Future<void> formMahasiswa([Map<String, dynamic>? data]) async {
    final fields = {
      'nim': 'NIM',
      'nama': 'Nama Mahasiswa',
      'prodi': 'Program Studi',
      'fakultas': 'Fakultas',
      'angkatan': 'Angkatan',
      'gambar_url': 'URL Gambar',
    };

    final controllers = {
      for (final key in fields.keys)
        key: TextEditingController(
          text: data?[key]?.toString() ?? '',
        ),
    };

    final formKey = GlobalKey<FormState>();

    final hasil = await showDialog<Map<String, String>>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(
          data == null ? 'Tambah Mahasiswa' : 'Edit Mahasiswa',
        ),
        content: SizedBox(
          width: 400,
          child: Form(
            key: formKey,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: fields.entries.map((field) {
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: TextFormField(
                      controller: controllers[field.key],
                      decoration: InputDecoration(
                        labelText: field.value,
                        border: const OutlineInputBorder(),
                      ),
                      keyboardType: field.key == 'angkatan'
                          ? TextInputType.number
                          : TextInputType.text,
                      validator: (value) {
                        final teks = value?.trim() ?? '';

                        if (field.key != 'gambar_url' &&
                            teks.isEmpty) {
                          return 'Kolom wajib diisi';
                        }

                        if (field.key == 'angkatan') {
                          final tahun = int.tryParse(teks);
                          if (tahun == null ||
                              tahun < 1901 ||
                              tahun > 2155) {
                            return 'Angkatan tidak valid';
                          }
                        }

                        return null;
                      },
                    ),
                  );
                }).toList(),
              ),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () {
              if (!formKey.currentState!.validate()) return;

              Navigator.pop(ctx, {
                for (final entry in controllers.entries)
                  entry.key: entry.value.text.trim(),
              });
            },
            child: const Text('Simpan'),
          ),
        ],
      ),
    );

Future.delayed(const Duration(milliseconds: 500), () {
  for (final controller in controllers.values) {
    controller.dispose();
  }
});

    if (hasil == null) return;

    try {
      final response = data == null
          ? await http.post(
              Uri.parse(mahasiswaApi),
              headers: {'Content-Type': 'application/json'},
              body: jsonEncode(hasil),
            )
          : await http.put(
              Uri.parse('$mahasiswaApi?id=${data['id']}'),
              headers: {'Content-Type': 'application/json'},
              body: jsonEncode(hasil),
            );

      if (response.statusCode == 200 ||
          response.statusCode == 201) {
        pesan('Data berhasil disimpan');
        if (mounted) await ambilData();
      } else {
        pesan('Gagal menyimpan: ${response.body}');
      }
    } catch (e) {
      pesan('Terjadi kesalahan: $e');
    }
  }

  Future<void> hapusData(dynamic id) async {
    final konfirmasi = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus Mahasiswa'),
        content: const Text(
          'Apakah kamu yakin ingin menghapus data ini?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );

    if (konfirmasi != true) return;

    try {
      final response = await http.delete(
        Uri.parse('$mahasiswaApi?id=$id'),
      );

      if (response.statusCode == 200) {
        pesan('Data berhasil dihapus');
        if (mounted) await ambilData();
      } else {
        pesan('Gagal menghapus data');
      }
    } catch (e) {
      pesan('Terjadi kesalahan: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Data Mahasiswa'),
        backgroundColor: const Color(0xFF6495ED),
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            onPressed: ambilData,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : error != null
              ? Center(child: Text(error!))
              : mahasiswa.isEmpty
                  ? const Center(
                      child: Text('Belum ada data mahasiswa'),
                    )
                  : SingleChildScrollView(
                      padding: const EdgeInsets.all(16),
                      child: SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: DataTable(
                          columns: const [
                            DataColumn(label: Text('No')),
                            DataColumn(label: Text('Profil')),
                            DataColumn(label: Text('NIM')),
                            DataColumn(label: Text('Nama')),
                            DataColumn(label: Text('Prodi')),
                            DataColumn(label: Text('Fakultas')),
                            DataColumn(label: Text('Angkatan')),
                            DataColumn(label: Text('Aksi')),
                          ],
                          rows: List.generate(mahasiswa.length, (i) {
                            final m = mahasiswa[i];

                            return DataRow(cells: [
                              DataCell(Text('${i + 1}')),

DataCell(
  ClipOval(
    child: Image.network(
      m['gambar_url']?.toString() ?? '',
      webHtmlElementStrategy: WebHtmlElementStrategy.fallback,
      width: 45,
      height: 45,
      fit: BoxFit.cover,
      errorBuilder: (context, error, stackTrace) {
        return const Icon(
          Icons.account_circle,
          size: 45,
          color: Colors.grey,
        );
      },
    ),
  ),
),

                              DataCell(Text('${m['nim']}')),
                              DataCell(Text('${m['nama']}')),
                              DataCell(Text('${m['prodi']}')),
                              DataCell(Text('${m['fakultas']}')),
                              DataCell(Text('${m['angkatan']}')),
                              DataCell(
                                Row(
                                  children: [
                                    IconButton(
                                      icon: const Icon(
                                        Icons.edit,
                                        color: Colors.blue,
                                      ),
                                      onPressed: () => formMahasiswa(
                                        Map<String, dynamic>.from(m),
                                      ),
                                    ),
                                    IconButton(
                                      icon: const Icon(
                                        Icons.delete,
                                        color: Colors.red,
                                      ),
                                      onPressed: () =>
                                          hapusData(m['id']),
                                    ),
                                  ],
                                ),
                              ),
                            ]);
                          }),
                        ),
                      ),
                    ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => formMahasiswa(),
        icon: const Icon(Icons.add),
        label: const Text('Tambah Mahasiswa'),
      ),
    );
  }
}
