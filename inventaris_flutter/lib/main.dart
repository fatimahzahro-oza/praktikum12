
import 'package:flutter/material.dart';
import 'inventaris_page.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Sistem Informasi',
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF6495ED),
        ),
        scaffoldBackgroundColor: const Color(0xFFF0F6FF),
      ),
      home: const DashboardPage(),
    );
  }
}

class DashboardPage extends StatelessWidget {
  const DashboardPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Sistem Informasi'),
        backgroundColor: const Color(0xFF6495ED),
        foregroundColor: Colors.white,
        centerTitle: true,
      ),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 500),
            child: Column(
              children: [
                const Icon(
                  Icons.dashboard_rounded,
                  size: 80,
                  color: Color(0xFF6495ED),
                ),
                const SizedBox(height: 16),
                const Text(
                  'Selamat Datang!',
                  style: TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const Text('Silakan pilih menu yang tersedia'),
                const SizedBox(height: 30),

                menuCard(
                  context,
                  Icons.inventory_2_outlined,
                  'Inventaris',
                  'Kelola data barang',
                  const BarangPage(),
                ),

                const SizedBox(height: 16),

                menuCard(
                  context,
                  Icons.school_outlined,
                  'Data Mahasiswa',
                  'Kelola informasi mahasiswa',
                  const MahasiswaPage(),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget menuCard(
    BuildContext context,
    IconData icon,
    String title,
    String subtitle,
    Widget page,
  ) {
    return Card(
      color: Colors.white,
      elevation: 2,
      child: ListTile(
        contentPadding: const EdgeInsets.all(20),
        leading: Icon(
          icon,
          size: 40,
          color: const Color(0xFF6495ED),
        ),
        title: Text(
          title,
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
        subtitle: Text(subtitle),
        trailing: const Icon(Icons.arrow_forward_ios),
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => page),
          );
        },
      ),
    );
  }
}

class InventarisPage extends StatelessWidget {
  const InventarisPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Inventaris'),
      ),
      body: const Center(
        child: Text('Halaman Inventaris'),
      ),
    );
  }
}

class MahasiswaPage extends StatelessWidget {
  const MahasiswaPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Data Mahasiswa'),
      ),
      body: const Center(
        child: Text('Halaman Data Mahasiswa'),
      ),
    );
  }
}
