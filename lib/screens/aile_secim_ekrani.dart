import 'dart:math';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/material.dart';

import 'ana_ekran.dart';

class AileSecimEkrani extends StatefulWidget {
  const AileSecimEkrani({super.key});

  @override
  State<AileSecimEkrani> createState() => _AileSecimEkraniState();
}

class _AileSecimEkraniState extends State<AileSecimEkrani> {
  final _kodC = TextEditingController();
  final dbRef = FirebaseDatabase.instance.ref();
  final user = FirebaseAuth.instance.currentUser;

  @override
  void dispose() {
    _kodC.dispose();
    super.dispose();
  }

  Future<void> _aileOlustur() async {
    if (user == null) return;
    final yeniKod = Random().nextInt(900000).toString().padLeft(6, '0');
    final snap = await dbRef.child("Kullanicilar/${user!.uid}/isim").get();
    final isim = snap.value?.toString() ?? "Yeni";

    await dbRef.child("Aileler/$yeniKod").set({
      "aileIsmi": "$isim Ailesi",
      "KapiDurumu": {"durum": "KAPALI"},
      "Deprem": false,
      "Uyeler": {user!.uid: true},
    });
    await dbRef
        .child("Kullanicilar/${user!.uid}")
        .update({"aileKodu": yeniKod, "rol": "Yönetici"});

    if (!mounted) return;
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (c) => const AnaEkran()),
    );
  }

  Future<void> _aileyeKatil() async {
    if (user == null) return;
    final kod = _kodC.text.trim();
    if (kod.length < 6) return;
    final snap = await dbRef.child("Aileler/$kod").get();
    if (snap.exists) {
      await dbRef.child("Kullanicilar/${user!.uid}").update({"aileKodu": kod});
      await dbRef.child("Aileler/$kod/Uyeler/${user!.uid}").set(true);
      if (!mounted) return;
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (c) => const AnaEkran()),
      );
    } else {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Geçersiz Aile Kodu!")),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textColor = isDark ? Colors.white : const Color(0xFF1E293B);

    return Scaffold(
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(35.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.home_max_outlined, size: 90, color: textColor),
              const SizedBox(height: 25),
              Text(
                "EVİNİZİ KURUN",
                style: TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.w900,
                  color: textColor,
                ),
              ),
              const SizedBox(height: 50),
              ElevatedButton(
                onPressed: _aileOlustur,
                style: ElevatedButton.styleFrom(
                  backgroundColor:
                      isDark ? const Color(0xFF38BDF8) : const Color(0xFF1E293B),
                  foregroundColor: isDark ? Colors.black : Colors.white,
                  minimumSize: const Size(double.infinity, 60),
                ),
                child: const Text("YENİ AİLE AĞI OLUŞTUR (Yönetici)"),
              ),
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 25),
                child: Text(
                  "VEYA",
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: Colors.grey,
                  ),
                ),
              ),
              TextField(
                controller: _kodC,
                decoration: InputDecoration(
                  labelText: "6 Haneli Davet Kodu",
                  filled: true,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(15),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
              const SizedBox(height: 15),
              ElevatedButton(
                onPressed: _aileyeKatil,
                style: ElevatedButton.styleFrom(
                  minimumSize: const Size(double.infinity, 60),
                ),
                child: const Text("AİLEYE KATIL"),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
