import 'package:flutter/material.dart';

class HakkimizdaSayfasi extends StatelessWidget {
  const HakkimizdaSayfasi({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Hakkımızda")),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(30),
        child: Column(
          children: [
            const Icon(Icons.home_max_outlined, size: 80, color: Colors.teal),
            const SizedBox(height: 20),
            const Text(
              "AKILLI KAPI",
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.w900,
                letterSpacing: 3,
              ),
            ),
            const Text("Versiyon 1.0.0", style: TextStyle(color: Colors.grey)),
            const SizedBox(height: 40),
            const ListTile(
              leading: Icon(Icons.email),
              title: Text("destek@akillikapi.com"),
            ),
            const ListTile(
              leading: Icon(Icons.phone),
              title: Text("+90 850 123 45 67"),
            ),
            const Divider(height: 60),
            const Text(
              "GERİ BİLDİRİM GÖNDER",
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),
            const TextField(
              maxLines: 4,
              decoration: InputDecoration(
                hintText: "Düşüncelerinizi buraya yazın...",
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 15),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text("Geri bildiriminiz ulaştı, teşekkürler!"),
                  ),
                );
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF1E293B),
                foregroundColor: Colors.white,
                minimumSize: const Size(double.infinity, 50),
              ),
              child: const Text("GÖNDER"),
            ),
          ],
        ),
      ),
    );
  }
}
