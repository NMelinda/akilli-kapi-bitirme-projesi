import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/material.dart';

class ProfilSayfasi extends StatefulWidget {
  final String uid;
  final String isim;
  final String rol;
  final String aileKodu;

  const ProfilSayfasi({
    super.key,
    required this.uid,
    required this.isim,
    required this.rol,
    required this.aileKodu,
  });

  @override
  State<ProfilSayfasi> createState() => _ProfilSayfasiState();
}

class _ProfilSayfasiState extends State<ProfilSayfasi> {
  late TextEditingController _isimC;

  @override
  void initState() {
    super.initState();
    _isimC = TextEditingController(text: widget.isim);
  }

  @override
  void dispose() {
    _isimC.dispose();
    super.dispose();
  }

  void _fotoSec() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              "Fotoğraf Kaynağı Seçin",
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
            ),
            const SizedBox(height: 20),
            ListTile(
              leading: const Icon(Icons.photo_library),
              title: const Text("Galeriden Seç"),
              onTap: () {
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text("Galeri açılıyor..."),
                    backgroundColor: Colors.teal,
                  ),
                );
              },
            ),
            ListTile(
              leading: const Icon(Icons.camera_alt),
              title: const Text("Kamera ile Çek"),
              onTap: () {
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text("Kamera açılıyor..."),
                    backgroundColor: Colors.teal,
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _isimKaydet() async {
    final yeniIsim = _isimC.text.trim();
    if (yeniIsim.isEmpty) return;

    await FirebaseDatabase.instance
        .ref()
        .child("Kullanicilar/${widget.uid}")
        .update({"isim": yeniIsim});

    if (widget.rol == "Yönetici" && widget.aileKodu.isNotEmpty) {
      await FirebaseDatabase.instance
          .ref()
          .child("Aileler/${widget.aileKodu}")
          .update({"aileIsmi": "$yeniIsim Ailesi"});
    }

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text("İsim başarıyla güncellendi!"),
        backgroundColor: Colors.green,
      ),
    );
    Navigator.pop(context, yeniIsim);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Profil Düzenle")),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Center(
            child: Stack(
              children: [
                const CircleAvatar(
                  radius: 60,
                  backgroundColor: Colors.blueGrey,
                  child: Icon(Icons.person, size: 60, color: Colors.white),
                ),
                Positioned(
                  bottom: 0,
                  right: 0,
                  child: GestureDetector(
                    onTap: _fotoSec,
                    child: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: Colors.teal,
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 3),
                      ),
                      child: const Icon(
                        Icons.camera_alt,
                        size: 20,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 40),
          TextField(
            controller: _isimC,
            decoration: const InputDecoration(
              labelText: "İsim Soyisim",
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 15),
          ElevatedButton(
            onPressed: _isimKaydet,
            style: ElevatedButton.styleFrom(
              minimumSize: const Size(double.infinity, 50),
              backgroundColor: const Color(0xFF1E293B),
              foregroundColor: Colors.white,
            ),
            child: const Text("KAYDET"),
          ),
          const Divider(height: 60),
          const Text(
            "Mevcut Rolünüz",
            style: TextStyle(fontWeight: FontWeight.bold, color: Colors.grey),
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(15),
            decoration: BoxDecoration(
              color: Colors.blueGrey.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  widget.rol,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                if (widget.rol == "Yönetici")
                  const Row(
                    children: [
                      Icon(Icons.verified, color: Colors.teal, size: 18),
                      SizedBox(width: 5),
                      Text(
                        "Sistem Yöneticisi",
                        style: TextStyle(
                          color: Colors.teal,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
