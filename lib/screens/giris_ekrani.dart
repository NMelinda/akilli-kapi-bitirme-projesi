import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/material.dart';

import 'aile_secim_ekrani.dart';
import 'splash_ekrani.dart';

class GirisEkrani extends StatefulWidget {
  const GirisEkrani({super.key});

  @override
  State<GirisEkrani> createState() => _GirisEkraniState();
}

class _GirisEkraniState extends State<GirisEkrani> {
  final _mailC = TextEditingController();
  final _sifreC = TextEditingController();
  final _isimC = TextEditingController();

  String _secilenRol = "Çocuk";
  final List<String> _rolSecenekleri = ["Eş", "Çocuk", "Akraba", "Misafir"];
  bool _kayit = false;

  @override
  void dispose() {
    _mailC.dispose();
    _sifreC.dispose();
    _isimC.dispose();
    super.dispose();
  }

  Future<void> _gonder() async {
    try {
      if (_kayit) {
        final isim = _isimC.text.trim();
        if (isim.isEmpty) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text("Lütfen ad soyad girin.")),
          );
          return;
        }
        final cred = await FirebaseAuth.instance.createUserWithEmailAndPassword(
          email: _mailC.text.trim(),
          password: _sifreC.text.trim(),
        );
        await FirebaseDatabase.instance
            .ref()
            .child("Kullanicilar/${cred.user!.uid}")
            .set({"isim": isim, "rol": _secilenRol});
        if (!mounted) return;
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (c) => const AileSecimEkrani()),
        );
      } else {
        await FirebaseAuth.instance.signInWithEmailAndPassword(
          email: _mailC.text.trim(),
          password: _sifreC.text.trim(),
        );
        if (!mounted) return;
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (c) => const SplashEkran()),
        );
      }
    } on FirebaseAuthException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.message ?? "Giriş veya kayıt işlemi başarısız oldu."),
          backgroundColor: Colors.redAccent,
        ),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Beklenmeyen bir hata oluştu. Tekrar deneyin."),
          backgroundColor: Colors.redAccent,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(40),
          child: Column(
            children: [
              const Icon(Icons.shield, size: 80, color: Color(0xFF1E293B)),
              const SizedBox(height: 20),
              Text(
                _kayit ? "HESAP OLUŞTUR" : "SİSTEME GİRİŞ",
                style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900),
              ),
              const SizedBox(height: 40),
              if (_kayit)
                TextField(
                  controller: _isimC,
                  decoration: InputDecoration(
                    labelText: "Ad Soyad",
                    filled: true,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(15),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
              if (_kayit) const SizedBox(height: 15),
              if (_kayit)
                DropdownButtonFormField<String>(
                  initialValue: _secilenRol,
                  decoration: InputDecoration(
                    labelText: "Ailedeki Rolünüz",
                    filled: true,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(15),
                      borderSide: BorderSide.none,
                    ),
                  ),
                  items: _rolSecenekleri
                      .map((r) => DropdownMenuItem(value: r, child: Text(r)))
                      .toList(),
                  onChanged: (v) => setState(() => _secilenRol = v!),
                ),
              if (_kayit) const SizedBox(height: 15),
              TextField(
                controller: _mailC,
                keyboardType: TextInputType.emailAddress,
                decoration: InputDecoration(
                  labelText: "E-posta",
                  filled: true,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(15),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
              const SizedBox(height: 15),
              TextField(
                controller: _sifreC,
                obscureText: true,
                decoration: InputDecoration(
                  labelText: "Şifre",
                  filled: true,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(15),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
              const SizedBox(height: 30),
              ElevatedButton(
                onPressed: _gonder,
                style: ElevatedButton.styleFrom(
                  minimumSize: const Size(double.infinity, 55),
                  backgroundColor: const Color(0xFF1E293B),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(15),
                  ),
                ),
                child: Text(
                  _kayit ? "KAYIT OL" : "GİRİŞ YAP",
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              TextButton(
                onPressed: () => setState(() => _kayit = !_kayit),
                child: Text(
                  _kayit ? "Zaten hesabım var" : "Yeni Hesap Oluştur",
                  style: const TextStyle(color: Colors.grey),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
