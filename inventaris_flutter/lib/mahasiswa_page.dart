
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

const mahasiswaApi = 'http://127.0.0.1:8000/mahasiswa.php';
const warnaBiru = Color(0xFF6495ED);
const warnaLatar = Color(0xFFF4F7FC);

class MahasiswaPage extends StatefulWidget {
  const MahasiswaPage({super.key});

  @override
  State<MahasiswaPage> createState() => _MahasiswaPageState();
}

class _MahasiswaPageState extends State<MahasiswaPage> {
  List<dynamic> mahasiswa = [];

  bool loading = true;
  bool memproses = false;
  String? error;
  String pencarian = '';

  final cariController = TextEditingController();

  int get totalProdi => mahasiswa
      .map((m) => m['prodi'].toString().trim().toLowerCase())
      .where((v) => v.isNotEmpty)
      .toSet()
      .length;

  int get totalFakultas => mahasiswa
      .map((m) => m['fakultas'].toString().trim().toLowerCase())
      .where((v) => v.isNotEmpty)
      .toSet()
      .length;

  List<dynamic> get hasilPencarian {
    final kata = pencarian.trim().toLowerCase();

    return mahasiswa.where((m) {
      return ['nama', 'nim', 'prodi', 'fakultas', 'angkatan']
          .any((key) =>
              (m[key]?.toString() ?? '')
                  .toLowerCase()
                  .contains(kata));
    }).toList();
  }

  @override
  void initState() {
    super.initState();
    ambilData();
  }

  @override
  void dispose() {
    cariController.dispose();
    super.dispose();
  }

  Future<void> ambilData() async {
    if (!mounted) return;

    setState(() {
      loading = true;
      error = null;
    });

    try {
      final response = await http
          .get(Uri.parse(mahasiswaApi))
          .timeout(const Duration(seconds: 10));

      if (response.statusCode != 200) {
        throw Exception('Gagal mengambil data');
      }

      final data = jsonDecode(response.body) as List;

      if (!mounted) return;

      setState(() {
        mahasiswa = data;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        error = 'Gagal terhubung ke API: $e';
      });
    } finally {
      if (mounted) {
        setState(() => loading = false);
      }
    }
  }

  void pesan(String teks, {bool gagal = false}) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(teks),
        backgroundColor: gagal ? Colors.red : warnaBiru,
      ),
    );
  }

  Future<void> formMahasiswa(
      [Map<String, dynamic>? data]) async {
    if (loading || memproses) return;

    final hasil = await Navigator.push<Map<String, String>>(
      context,
      MaterialPageRoute(
        builder: (_) => MahasiswaFormPage(data: data),
      ),
    );

    if (hasil == null || !mounted) return;

    setState(() => memproses = true);

    try {
      final response = await (data == null
          ? http.post(
              Uri.parse(mahasiswaApi),
              headers: {'Content-Type': 'application/json'},
              body: jsonEncode(hasil),
            )
          : http.put(
              Uri.parse('$mahasiswaApi?id=${data['id']}'),
              headers: {'Content-Type': 'application/json'},
              body: jsonEncode(hasil),
            )).timeout(const Duration(seconds: 10));

      if (response.statusCode >= 200 &&
          response.statusCode < 300) {
        pesan(
          data == null
              ? 'Mahasiswa berhasil ditambahkan'
              : 'Data mahasiswa berhasil diperbarui',
        );

        await ambilData();
      } else {
        pesan(
          'Gagal menyimpan: ${response.body}',
          gagal: true,
        );
      }
    } catch (e) {
      pesan('Terjadi kesalahan: $e', gagal: true);
    } finally {
      if (mounted) {
        setState(() => memproses = false);
      }
    }
  }

  Future<void> hapusData(dynamic id, String nama) async {
    final konfirmasi = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        icon: const Icon(
          Icons.delete_outline,
          color: Colors.red,
          size: 40,
        ),
        title: const Text('Hapus Mahasiswa'),
        content: Text(
          'Apakah kamu yakin ingin menghapus data $nama?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Colors.red,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );

    if (konfirmasi != true || !mounted) return;

    setState(() => memproses = true);

    try {
      final response = await http
          .delete(Uri.parse('$mahasiswaApi?id=$id'))
          .timeout(const Duration(seconds: 10));

      if (response.statusCode >= 200 &&
          response.statusCode < 300) {
        pesan('Data mahasiswa berhasil dihapus');
        await ambilData();
      } else {
        pesan('Gagal menghapus data', gagal: true);
      }
    } catch (e) {
      pesan('Terjadi kesalahan: $e', gagal: true);
    } finally {
      if (mounted) {
        setState(() => memproses = false);
      }
    }
  }

  Widget kartuRingkasan(
    String judul,
    String jumlah,
    IconData icon,
  ) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: const Color(0xFFE0E5EE),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: const Color(0xFFE5EEFF),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              icon,
              color: warnaBiru,
              size: 26,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            judul,
            style: const TextStyle(
              color: Colors.black54,
              fontSize: 13,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            jumlah,
            style: const TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.bold,
              color: Color(0xFF234579),
            ),
          ),
        ],
      ),
    );
  }

  Widget fotoProfil(String url) {
    const pengganti = CircleAvatar(
      radius: 24,
      backgroundColor: Color(0xFFE5EEFF),
      child: Icon(
        Icons.person_outline,
        color: warnaBiru,
        size: 28,
      ),
    );

    if (url.trim().isEmpty) return pengganti;

    return ClipOval(
      child: Image.network(
        url,
        webHtmlElementStrategy:
            WebHtmlElementStrategy.fallback,
        width: 48,
        height: 48,
        fit: BoxFit.cover,
        errorBuilder: (context, error, stackTrace) {
          return pengganti;
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final data = hasilPencarian;
    final sibuk = loading || memproses;

    return Scaffold(
      backgroundColor: warnaLatar,

      appBar: AppBar(
        title: const Text(
          'Data Mahasiswa',
          style: TextStyle(
            fontWeight: FontWeight.bold,
          ),
        ),
        backgroundColor: warnaBiru,
        foregroundColor: Colors.white,
        centerTitle: true,
        elevation: 0,
        actions: [
          IconButton(
            onPressed: sibuk ? null : ambilData,
            icon: const Icon(Icons.refresh),
            tooltip: 'Muat ulang',
          ),
        ],
      ),

      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(
          20, 20, 20, 100,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Ringkasan Mahasiswa',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),

            const SizedBox(height: 14),

            LayoutBuilder(
              builder: (context, constraints) {
                final kartu = [
                  kartuRingkasan(
                    'Total Mahasiswa',
                    '${mahasiswa.length}',
                    Icons.groups_outlined,
                  ),
                  kartuRingkasan(
                    'Program Studi',
                    '$totalProdi',
                    Icons.school_outlined,
                  ),
                  kartuRingkasan(
                    'Fakultas',
                    '$totalFakultas',
                    Icons.apartment_outlined,
                  ),
                ];

                if (constraints.maxWidth < 500) {
                  return Column(
                    crossAxisAlignment:
                        CrossAxisAlignment.stretch,
                    children: [
                      kartu[0],
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(child: kartu[1]),
                          const SizedBox(width: 12),
                          Expanded(child: kartu[2]),
                        ],
                      ),
                    ],
                  );
                }

                return Row(
                  children: [
                    Expanded(child: kartu[0]),
                    const SizedBox(width: 14),
                    Expanded(child: kartu[1]),
                    const SizedBox(width: 14),
                    Expanded(child: kartu[2]),
                  ],
                );
              },
            ),

            const SizedBox(height: 24),

            TextField(
              controller: cariController,
              onChanged: (value) {
                setState(() => pencarian = value);
              },
              decoration: InputDecoration(
                hintText: 'Cari nama, NIM, prodi, atau fakultas...',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: pencarian.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.close),
                        onPressed: () {
                          cariController.clear();
                          setState(() => pencarian = '');
                        },
                      )
                    : null,
                filled: true,
                fillColor: Colors.white,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: const BorderSide(
                    color: Color(0xFFE0E5EE),
                  ),
                ),
              ),
            ),

            const SizedBox(height: 24),

            Row(
              mainAxisAlignment:
                  MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Daftar Mahasiswa',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  '${data.length} mahasiswa',
                  style: const TextStyle(
                    color: Colors.black54,
                  ),
                ),
              ],
            ),

            const SizedBox(height: 12),

            if (sibuk)
              const LinearProgressIndicator(),

            if (error != null)
              Padding(
                padding: const EdgeInsets.all(12),
                child: Text(
                  error!,
                  style: const TextStyle(
                    color: Colors.red,
                  ),
                ),
              ),

            if (data.isEmpty)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(40),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(
                  children: [
                    const Icon(
                      Icons.groups_outlined,
                      size: 55,
                      color: Colors.grey,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      loading
                          ? 'Memuat data...'
                          : error != null
                              ? 'Data gagal dimuat'
                              : pencarian.isNotEmpty
                                  ? 'Mahasiswa tidak ditemukan'
                                  : 'Belum ada data mahasiswa',
                    ),
                  ],
                ),
              )
            else
              Container(
                width: double.infinity,
                clipBehavior: Clip.antiAlias,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: const Color(0xFFE0E5EE),
                  ),
                ),
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    return SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: ConstrainedBox(
                        constraints: BoxConstraints(
                          minWidth: constraints.maxWidth,
                        ),
                        child: DataTable(
                          headingRowColor:
                              WidgetStateProperty.all(
                            const Color(0xFFDFEAFC),
                          ),
                          headingTextStyle: const TextStyle(
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF234579),
                          ),
                          columnSpacing: 24,
                          dataRowMinHeight: 70,
                          dataRowMaxHeight: 85,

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

                          rows: List.generate(
                            data.length,
                            (i) {
                              final m = data[i];

                              return DataRow(
                                cells: [
                                  DataCell(Text('${i + 1}')),

                                  DataCell(
                                    fotoProfil(
                                      m['gambar_url']
                                              ?.toString() ??
                                          '',
                                    ),
                                  ),

                                  DataCell(
                                    Text('${m['nim']}'),
                                  ),

                                  DataCell(
                                    Text(
                                      '${m['nama']}',
                                      style: const TextStyle(
                                        fontWeight:
                                            FontWeight.w600,
                                      ),
                                    ),
                                  ),

                                  DataCell(
                                    Text('${m['prodi']}'),
                                  ),

                                  DataCell(
                                    Text('${m['fakultas']}'),
                                  ),

                                  DataCell(
                                    Container(
                                      padding:
                                          const EdgeInsets
                                              .symmetric(
                                        horizontal: 12,
                                        vertical: 6,
                                      ),
                                      decoration: BoxDecoration(
                                        color: const Color(
                                          0xFFE5EEFF,
                                        ),
                                        borderRadius:
                                            BorderRadius
                                                .circular(8),
                                      ),
                                      child: Text(
                                        '${m['angkatan']}',
                                        style: const TextStyle(
                                          color: Color(
                                            0xFF234579,
                                          ),
                                          fontWeight:
                                              FontWeight.bold,
                                        ),
                                      ),
                                    ),
                                  ),

                                  DataCell(
                                    Row(
                                      mainAxisSize:
                                          MainAxisSize.min,
                                      children: [
                                        IconButton(
                                          tooltip: 'Edit',
                                          icon: const Icon(
                                            Icons.edit_outlined,
                                            color: warnaBiru,
                                          ),
                                          onPressed: sibuk
                                              ? null
                                              : () =>
                                                  formMahasiswa(
                                                    Map<String,
                                                        dynamic>
                                                        .from(m),
                                                  ),
                                        ),

                                        IconButton(
                                          tooltip: 'Hapus',
                                          icon: const Icon(
                                            Icons.delete_outline,
                                            color: Colors.red,
                                          ),
                                          onPressed: sibuk
                                              ? null
                                              : () => hapusData(
                                                    m['id'],
                                                    '${m['nama']}',
                                                  ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              );
                            },
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
          ],
        ),
      ),

      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: warnaBiru,
        foregroundColor: Colors.white,
        onPressed: sibuk ? null : () => formMahasiswa(),
        icon: const Icon(Icons.add),
        label: const Text('Tambah Mahasiswa'),
      ),
    );
  }
}

class MahasiswaFormPage extends StatefulWidget {
  final Map<String, dynamic>? data;

  const MahasiswaFormPage({
    super.key,
    this.data,
  });

  @override
  State<MahasiswaFormPage> createState() =>
      _MahasiswaFormPageState();
}

class _MahasiswaFormPageState
    extends State<MahasiswaFormPage> {
  final formKey = GlobalKey<FormState>();

  final fields = {
    'nim': 'NIM',
    'nama': 'Nama Mahasiswa',
    'prodi': 'Program Studi',
    'fakultas': 'Fakultas',
    'angkatan': 'Angkatan',
    'gambar_url': 'URL Foto Profil',
  };

  final icons = {
    'nim': Icons.badge_outlined,
    'nama': Icons.person_outline,
    'prodi': Icons.school_outlined,
    'fakultas': Icons.apartment_outlined,
    'angkatan': Icons.calendar_today_outlined,
    'gambar_url': Icons.image_outlined,
  };

  late final Map<String, TextEditingController> controllers;

  @override
  void initState() {
    super.initState();

    controllers = {
      for (final key in fields.keys)
        key: TextEditingController(
          text: widget.data?[key]?.toString() ?? '',
        ),
    };
  }

  @override
  void dispose() {
    for (final controller in controllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  InputDecoration dekorasi(
    String label,
    IconData icon,
  ) {
    return InputDecoration(
      labelText: label,
      prefixIcon: Icon(icon, color: warnaBiru),
      filled: true,
      fillColor: warnaLatar,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(
          color: Color(0xFFE0E5EE),
        ),
      ),
    );
  }

  Widget previewFoto() {
    final url = controllers['gambar_url']!.text.trim();

    const pengganti = CircleAvatar(
      radius: 45,
      backgroundColor: Color(0xFFE5EEFF),
      child: Icon(
        Icons.person_outline,
        color: warnaBiru,
        size: 50,
      ),
    );

    if (url.isEmpty) return pengganti;

    return ClipOval(
      child: Image.network(
        url,
        webHtmlElementStrategy:
            WebHtmlElementStrategy.fallback,
        width: 90,
        height: 90,
        fit: BoxFit.cover,
        errorBuilder: (context, error, stackTrace) {
          return pengganti;
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final edit = widget.data != null;

    return Scaffold(
      backgroundColor: warnaLatar,

      appBar: AppBar(
        title: Text(
          edit ? 'Edit Mahasiswa' : 'Tambah Mahasiswa',
        ),
        backgroundColor: warnaBiru,
        foregroundColor: Colors.white,
        centerTitle: true,
      ),

      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: 650,
            ),
            child: Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: const Color(0xFFE0E5EE),
                ),
              ),

              child: Form(
                key: formKey,
                child: Column(
                  crossAxisAlignment:
                      CrossAxisAlignment.stretch,
                  children: [
                    Center(child: previewFoto()),

                    const SizedBox(height: 16),

                    Text(
                      edit
                          ? 'Perbarui Data Mahasiswa'
                          : 'Informasi Mahasiswa Baru',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                      ),
                    ),

                    const SizedBox(height: 8),

                    const Text(
                      'Lengkapi informasi mahasiswa di bawah ini.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Colors.black54,
                      ),
                    ),

                    const SizedBox(height: 28),

                    ...fields.entries.map((field) {
                      return Padding(
                        padding: const EdgeInsets.only(
                          bottom: 18,
                        ),
                        child: TextFormField(
                          controller: controllers[field.key],

                          decoration: dekorasi(
                            field.value,
                            icons[field.key]!,
                          ),

                          keyboardType:
                              field.key == 'angkatan'
                                  ? TextInputType.number
                                  : field.key == 'gambar_url'
                                      ? TextInputType.url
                                      : TextInputType.text,

                          onChanged:
                              field.key == 'gambar_url'
                                  ? (_) => setState(() {})
                                  : null,

                          validator: (value) {
                            final teks =
                                value?.trim() ?? '';

                            if (field.key != 'gambar_url' &&
                                teks.isEmpty) {
                              return '${field.value} wajib diisi';
                            }

                            if (field.key == 'angkatan') {
                              final tahun = int.tryParse(teks);

                              if (tahun == null ||
                                  tahun < 1901 ||
                                  tahun > 2155) {
                                return 'Angkatan tidak valid';
                              }
                            }

                            if (field.key == 'gambar_url' &&
                                teks.isNotEmpty) {
                              final uri = Uri.tryParse(teks);

                              if (uri == null ||
                                  uri.host.isEmpty ||
                                  (uri.scheme != 'http' &&
                                      uri.scheme != 'https')) {
                                return 'Masukkan URL foto yang valid';
                              }
                            }

                            return null;
                          },
                        ),
                      );
                    }),

                    const SizedBox(height: 10),

                    FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor: warnaBiru,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(
                          vertical: 16,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius:
                              BorderRadius.circular(12),
                        ),
                      ),
                      onPressed: () {
                        if (!formKey.currentState!.validate()) {
                          return;
                        }

                        Navigator.pop(context, {
                          for (final entry
                              in controllers.entries)
                            entry.key: entry.value.text.trim(),
                        });
                      },
                      icon: const Icon(Icons.save_outlined),
                      label: Text(
                        edit
                            ? 'Simpan Perubahan'
                            : 'Simpan Mahasiswa',
                      ),
                    ),

                    const SizedBox(height: 12),

                    OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(
                          vertical: 16,
                        ),
                      ),
                      onPressed: () => Navigator.pop(context),
                      child: const Text('Batal'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
