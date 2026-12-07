
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

const apiUrl = 'http://127.0.0.1:8000/barang.php';
const warnaBiru = Color(0xFF6495ED);
const warnaLatar = Color(0xFFF4F7FC);

class Barang {
  final int id;
  final String kode;
  final String nama;
  final int stok;

  const Barang({
    required this.id,
    required this.kode,
    required this.nama,
    required this.stok,
  });

  factory Barang.fromJson(Map<String, dynamic> json) => Barang(
    id: int.parse(json['id'].toString()),
    kode: json['kode'].toString(),
    nama: json['nama'].toString(),
    stok: int.parse(json['stok'].toString()),
  );
}

class ApiException implements Exception {
  final String message;

  ApiException(this.message);

  @override
  String toString() => message;
}

class BarangApi {
  final http.Client client;

  BarangApi(this.client);

  Future<dynamic> request(
    String method, {
    int? id,
    Map<String, dynamic>? body,
  }) async {
    final uri = Uri.parse(apiUrl).replace(
      queryParameters: id == null ? null : {'id': '$id'},
    );

    late http.Response response;

    try {
      response = await client
          .send(
            http.Request(method, uri)
              ..headers['Content-Type'] = 'application/json'
              ..body = body == null ? '' : jsonEncode(body),
          )
          .then(http.Response.fromStream)
          .timeout(const Duration(seconds: 10));
    } catch (e) {
      throw ApiException(
        'Tidak dapat menghubungi server: $e',
      );
    }

    dynamic data;

    if (response.body.isNotEmpty) {
      try {
        data = jsonDecode(response.body);
      } catch (_) {
        throw ApiException(
          'Respons server bukan JSON yang valid',
        );
      }
    }

    if (response.statusCode < 200 ||
        response.statusCode >= 300) {
      final pesan =
          data is Map ? data['error']?.toString() : null;

      throw ApiException(
        'HTTP ${response.statusCode}: '
        '${pesan ?? 'Permintaan gagal'}',
      );
    }

    return data;
  }

  Future<List<Barang>> semua() async {
    final data = await request('GET');

    if (data is! List) {
      throw ApiException('Format daftar tidak sesuai');
    }

    return data
        .map(
          (x) => Barang.fromJson(
            x as Map<String, dynamic>,
          ),
        )
        .toList();
  }

  Future<void> tambah(
    String kode,
    String nama,
    int stok,
  ) async {
    await request(
      'POST',
      body: {
        'kode': kode,
        'nama': nama,
        'stok': stok,
      },
    );
  }

  Future<void> ubah(
    Barang barang,
    String kode,
    String nama,
    int stok,
  ) async {
    await request(
      'PUT',
      id: barang.id,
      body: {
        'kode': kode,
        'nama': nama,
        'stok': stok,
      },
    );
  }

  Future<void> ubahStok(
    Barang barang,
    int stok,
  ) async {
    await request(
      'PATCH',
      id: barang.id,
      body: {'stok': stok},
    );
  }

  Future<void> hapus(Barang barang) async {
    await request('DELETE', id: barang.id);
  }
}

class BarangPage extends StatefulWidget {
  const BarangPage({super.key});

  @override
  State<BarangPage> createState() => _BarangPageState();
}

class _BarangPageState extends State<BarangPage> {
  final BarangApi api = BarangApi(http.Client());

  final TextEditingController cariController =
      TextEditingController();

  List<Barang> daftar = [];

  bool loading = false;
  bool memproses = false;
  String? pesanError;
  String pencarian = '';

  int get totalStok =>
      daftar.fold(0, (total, barang) => total + barang.stok);

  List<Barang> get hasilPencarian {
    final kata = pencarian.trim().toLowerCase();

    return daftar.where((barang) {
      return barang.nama.toLowerCase().contains(kata) ||
          barang.kode.toLowerCase().contains(kata);
    }).toList();
  }

  @override
  void initState() {
    super.initState();
    muat();
  }

  @override
  void dispose() {
    cariController.dispose();
    api.client.close();
    super.dispose();
  }

  Future<void> muat() async {
    setState(() {
      loading = true;
      pesanError = null;
    });

    try {
      final hasil = await api.semua();

      if (!mounted) return;

      setState(() => daftar = hasil);
    } catch (e) {
      if (!mounted) return;

      setState(() => pesanError = '$e');
    } finally {
      if (mounted) {
        setState(() => loading = false);
      }
    }
  }

  Future<void> aksi(
    Future<void> Function() fn,
    String pesan,
  ) async {
    if (memproses) return;

    setState(() => memproses = true);

    try {
      await fn();

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(pesan)),
      );

      await muat();
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('$e'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) {
        setState(() => memproses = false);
      }
    }
  }

  Future<void> bukaForm({Barang? barang}) async {
    final hasil =
        await Navigator.push<Map<String, dynamic>>(
      context,
      MaterialPageRoute(
        builder: (_) => BarangFormPage(barang: barang),
      ),
    );

    if (hasil == null || !mounted) return;

    await aksi(
      () => barang == null
          ? api.tambah(
              hasil['kode'] as String,
              hasil['nama'] as String,
              hasil['stok'] as int,
            )
          : api.ubah(
              barang,
              hasil['kode'] as String,
              hasil['nama'] as String,
              hasil['stok'] as int,
            ),
      barang == null
          ? 'Barang berhasil ditambahkan'
          : 'Barang berhasil diperbarui',
    );
  }

  Future<void> tambahSatuStok(Barang barang) async {
    await aksi(
      () => api.ubahStok(barang, barang.stok + 1),
      'Stok berhasil ditambahkan',
    );
  }

  Future<void> konfirmasiHapus(Barang barang) async {
    final setuju = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        icon: const Icon(
          Icons.delete_outline,
          color: Colors.red,
          size: 36,
        ),
        title: const Text('Hapus Barang'),
        content: Text(
          'Apakah kamu yakin ingin menghapus '
          '${barang.nama}?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Colors.red,
            ),
            onPressed: () => Navigator.pop(c, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );

    if (setuju == true && mounted) {
      await aksi(
        () => api.hapus(barang),
        'Barang berhasil dihapus',
      );
    }
  }

  Widget kartuRingkasan(
    String judul,
    String jumlah,
    IconData icon,
  ) {
    return Container(
      padding: const EdgeInsets.all(18),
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
              fontSize: 14,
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

  @override
  Widget build(BuildContext context) {
    final data = hasilPencarian;
    final sibuk = loading || memproses;

    return Scaffold(
      backgroundColor: warnaLatar,
      appBar: AppBar(
        title: const Text(
          'Inventaris Laboratorium',
          style: TextStyle(
            fontWeight: FontWeight.bold,
          ),
        ),
        backgroundColor: warnaBiru,
        foregroundColor: Colors.white,
        centerTitle: true,
        actions: [
          IconButton(
            onPressed: sibuk ? null : muat,
            icon: const Icon(Icons.refresh),
            tooltip: 'Muat ulang',
          ),
        ],
      ),

      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 100),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Ringkasan Inventaris',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),

            const SizedBox(height: 14),

            Row(
              children: [
                Expanded(
                  child: kartuRingkasan(
                    'Total Jenis Barang',
                    '${daftar.length}',
                    Icons.inventory_2_outlined,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: kartuRingkasan(
                    'Total Stok Barang',
                    '$totalStok',
                    Icons.widgets_outlined,
                  ),
                ),
              ],
            ),

            const SizedBox(height: 24),

            TextField(
              controller: cariController,
              onChanged: (value) {
                setState(() => pencarian = value);
              },
              decoration: InputDecoration(
                hintText: 'Cari nama atau kode barang...',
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
                  borderSide: const BorderSide(
                    color: Color(0xFFE0E5EE),
                  ),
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
                  'Daftar Barang',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  '${data.length} barang',
                  style: const TextStyle(
                    color: Colors.black54,
                  ),
                ),
              ],
            ),

            const SizedBox(height: 12),

            if (sibuk)
              const LinearProgressIndicator(),

            if (pesanError != null)
              Padding(
                padding: const EdgeInsets.all(12),
                child: Text(
                  pesanError!,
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
                      Icons.inventory_2_outlined,
                      size: 55,
                      color: Colors.grey,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      loading
                          ? 'Memuat data...'
                          : pesanError != null
                              ? 'Data gagal dimuat'
                              : pencarian.isNotEmpty
                                  ? 'Barang tidak ditemukan'
                                  : 'Belum ada data barang',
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
                          columnSpacing: 28,
                          dataRowMinHeight: 60,
                          dataRowMaxHeight: 70,
                          columns: const [
                            DataColumn(label: Text('No')),
                            DataColumn(label: Text('Kode')),
                            DataColumn(
                              label: Text('Nama Barang'),
                            ),
                            DataColumn(label: Text('Stok')),
                            DataColumn(label: Text('Aksi')),
                          ],
                          rows: List.generate(
                            data.length,
                            (index) {
                              final b = data[index];

                              return DataRow(
                                cells: [
                                  DataCell(
                                    Text('${index + 1}'),
                                  ),
                                  DataCell(Text(b.kode)),
                                  DataCell(
                                    Text(
                                      b.nama,
                                      style: const TextStyle(
                                        fontWeight:
                                            FontWeight.w500,
                                      ),
                                    ),
                                  ),
                                  DataCell(
                                    Container(
                                      padding:
                                          const EdgeInsets
                                              .symmetric(
                                        horizontal: 12,
                                        vertical: 6,
                                      ),
                                      decoration:
                                          BoxDecoration(
                                        color: b.stok > 0
                                            ? const Color(
                                                0xFFE5F5E9,
                                              )
                                            : const Color(
                                                0xFFFFE5E5,
                                              ),
                                        borderRadius:
                                            BorderRadius
                                                .circular(8),
                                      ),
                                      child: Text(
                                        '${b.stok}',
                                        style: TextStyle(
                                          fontWeight:
                                              FontWeight.bold,
                                          color: b.stok > 0
                                              ? Colors.green
                                              : Colors.red,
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
                                              : () => bukaForm(
                                                    barang: b,
                                                  ),
                                        ),
                                        IconButton(
                                          tooltip: 'Tambah stok',
                                          icon: const Icon(
                                            Icons.add_circle_outline,
                                            color: Colors.green,
                                          ),
                                          onPressed: sibuk
                                              ? null
                                              : () =>
                                                  tambahSatuStok(b),
                                        ),
                                        IconButton(
                                          tooltip: 'Hapus',
                                          icon: const Icon(
                                            Icons.delete_outline,
                                            color: Colors.red,
                                          ),
                                          onPressed: sibuk
                                              ? null
                                              : () =>
                                                  konfirmasiHapus(b),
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

      floatingActionButton:
          FloatingActionButton.extended(
        backgroundColor: warnaBiru,
        foregroundColor: Colors.white,
        onPressed: sibuk ? null : () => bukaForm(),
        icon: const Icon(Icons.add),
        label: const Text('Tambah Barang'),
      ),
    );
  }
}

class BarangFormPage extends StatefulWidget {
  final Barang? barang;

  const BarangFormPage({
    super.key,
    this.barang,
  });

  @override
  State<BarangFormPage> createState() =>
      _BarangFormPageState();
}

class _BarangFormPageState
    extends State<BarangFormPage> {
  final formKey = GlobalKey<FormState>();

  late final TextEditingController kode;
  late final TextEditingController nama;
  late final TextEditingController stok;

  @override
  void initState() {
    super.initState();

    kode = TextEditingController(
      text: widget.barang?.kode ?? '',
    );

    nama = TextEditingController(
      text: widget.barang?.nama ?? '',
    );

    stok = TextEditingController(
      text: widget.barang?.stok.toString() ?? '0',
    );
  }

  @override
  void dispose() {
    kode.dispose();
    nama.dispose();
    stok.dispose();
    super.dispose();
  }

  InputDecoration dekorasi(
    String label,
    String hint,
    IconData icon,
  ) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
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

  @override
  Widget build(BuildContext context) {
    final edit = widget.barang != null;

    return Scaffold(
      backgroundColor: warnaLatar,
      appBar: AppBar(
        title: Text(
          edit ? 'Edit Barang' : 'Tambah Barang',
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
                    const Icon(
                      Icons.inventory_2_outlined,
                      size: 55,
                      color: warnaBiru,
                    ),

                    const SizedBox(height: 14),

                    Text(
                      edit
                          ? 'Perbarui Data Barang'
                          : 'Informasi Barang Baru',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                      ),
                    ),

                    const SizedBox(height: 8),

                    const Text(
                      'Lengkapi informasi barang di bawah ini.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Colors.black54,
                      ),
                    ),

                    const SizedBox(height: 28),

                    TextFormField(
                      controller: kode,
                      decoration: dekorasi(
                        'Kode Barang',
                        'Contoh: BRG001',
                        Icons.qr_code,
                      ),
                      validator: (v) {
                        if (v == null || v.trim().isEmpty) {
                          return 'Kode barang wajib diisi';
                        }
                        return null;
                      },
                    ),

                    const SizedBox(height: 18),

                    TextFormField(
                      controller: nama,
                      decoration: dekorasi(
                        'Nama Barang',
                        'Masukkan nama barang',
                        Icons.inventory_2_outlined,
                      ),
                      validator: (v) {
                        if (v == null || v.trim().isEmpty) {
                          return 'Nama barang wajib diisi';
                        }
                        return null;
                      },
                    ),

                    const SizedBox(height: 18),

                    TextFormField(
                      controller: stok,
                      keyboardType: TextInputType.number,
                      decoration: dekorasi(
                        'Jumlah Stok',
                        'Masukkan jumlah stok',
                        Icons.numbers,
                      ),
                      validator: (v) {
                        final jumlah =
                            int.tryParse(v?.trim() ?? '');

                        if (jumlah == null || jumlah < 0) {
                          return 'Stok harus bilangan bulat '
                              'dan tidak boleh negatif';
                        }
                        return null;
                      },
                    ),

                    const SizedBox(height: 28),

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
                          'kode': kode.text.trim(),
                          'nama': nama.text.trim(),
                          'stok': int.parse(stok.text.trim()),
                        });
                      },
                      icon: const Icon(Icons.save_outlined),
                      label: Text(
                        edit
                            ? 'Simpan Perubahan'
                            : 'Simpan Barang',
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
