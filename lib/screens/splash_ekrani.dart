import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/material.dart';

import 'aile_secim_ekrani.dart';
import 'ana_ekran.dart';
import 'giris_ekrani.dart';

class SplashEkran extends StatefulWidget {
  const SplashEkran({super.key});

  @override
  State<SplashEkran> createState() => _SplashEkranState();
}

class _SplashEkranState extends State<SplashEkran> {
  @override
  void initState() {
    super.initState();
    Future.delayed(const Duration(seconds: 2), () async {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) {
        if (!mounted) return;
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (c) => const GirisEkrani()),
        );
      } else {
        final snap = await FirebaseDatabase.instance
            .ref()
            .child("Kullanicilar/${user.uid}/aileKodu")
            .get();
        if (!mounted) return;
        final hedef = (snap.exists && snap.value != null)
            ? const AnaEkran()
            : const AileSecimEkrani();
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (c) => hedef),
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      backgroundColor: Color(0xFF1E293B),
      body: Center(
        child: Text(
          "AKILLI KAPI",
          style: TextStyle(
            color: Colors.white,
            letterSpacing: 4,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }
}
