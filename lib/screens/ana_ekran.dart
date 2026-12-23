import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import 'aile_ayarlari_sayfasi.dart';
import 'giris_ekrani.dart';
import 'hakkimizda_sayfasi.dart';
import 'profil_sayfasi.dart';
import 'sistem_ayarlari_sayfasi.dart';

class AnaEkran extends StatefulWidget {
  const AnaEkran({super.key});

  @override
  State<AnaEkran> createState() => _AnaEkranState();
}

class _AnaEkranState extends State<AnaEkran> {
  final dbRef = FirebaseDatabase.instance.ref();
  final user = FirebaseAuth.instance.currentUser;

  String _aileKodu = "";
  String _isim = "Yükleniyor...";
  String _rol = "Üye";
  final Map<String, String> _uyelerIsimListesi = {};

  final bool _kameraAktif = false;
  bool _deprem = false;

  StreamSubscription<DatabaseEvent>? _kullaniciSub;
  StreamSubscription<DatabaseEvent>? _uyelerSub;
  StreamSubscription<DatabaseEvent>? _depremSub;
  final Map<String, StreamSubscription<DatabaseEvent>> _uyeIsimSublari = {};

  @override
  void initState() {
    super.initState();
    _ilkKurulum();
  }

  @override
  void dispose() {
    _kullaniciSub?.cancel();
    _aileAbonelikleriniIptalEt();
    super.dispose();
  }

  void _aileAbonelikleriniIptalEt() {
    _uyelerSub?.cancel();
    _uyelerSub = null;
    _depremSub?.cancel();
    _depremSub = null;
    for (final sub in _uyeIsimSublari.values) {
      sub.cancel();
    }
    _uyeIsimSublari.clear();
  }

  void _ilkKurulum() {
    if (user == null) return;

    _kullaniciSub =
        dbRef.child("Kullanicilar/${user!.uid}").onValue.listen((event) {
      if (!event.snapshot.exists || !mounted) return;
      final data = event.snapshot.value as Map;
      final yeniAileKodu = data['aileKodu']?.toString() ?? "";
      final aileDegisti = yeniAileKodu != _aileKodu;

      setState(() {
        _rol = data['rol']?.toString() ?? "Üye";
        _aileKodu = yeniAileKodu;
        _isim = data['isim']?.toString() ?? "Üye";
      });

      if (aileDegisti) {
        _aileAbonelikleriniIptalEt();
        _uyelerIsimListesi.clear();
        if (_aileKodu.isNotEmpty) {
          _aileyiDinle(_aileKodu);
        }
      }
    });
  }

  void _aileyiDinle(String aileKodu) {
    _uyelerSub = dbRef.child("Aileler/$aileKodu/Uyeler").onValue.listen((snap) {
      if (!snap.snapshot.exists || !mounted) return;
      final uyeler = snap.snapshot.value as Map;
      final aktifUidler = uyeler.keys.map((k) => k.toString()).toSet();

      for (final eskiUid in _uyeIsimSublari.keys.toList()) {
        if (!aktifUidler.contains(eskiUid)) {
          _uyeIsimSublari.remove(eskiUid)?.cancel();
          _uyelerIsimListesi.remove(eskiUid);
        }
      }

      for (final uid in aktifUidler) {
        if (_uyeIsimSublari.containsKey(uid)) continue;
        _uyeIsimSublari[uid] =
            dbRef.child("Kullanicilar/$uid/isim").onValue.listen((nameSnap) {
          if (nameSnap.snapshot.exists && mounted) {
            setState(() {
              _uyelerIsimListesi[uid] = nameSnap.snapshot.value.toString();
            });
          }
        });
      }
    });

    _depremSub = dbRef.child("Aileler/$aileKodu/Deprem").onValue.listen((e) {
      if (!mounted) return;
      final aktif = e.snapshot.value == true;
      setState(() => _deprem = aktif);
      if (aktif) {
        dbRef.child("Aileler/$aileKodu/KapiDurumu").set({"durum": "ACIK"});
      }
    });
  }

  void _kapiKontrol(String islem) {
    if (user == null || _aileKodu.isEmpty) return;
    dbRef.child("Aileler/$_aileKodu/KapiDurumu").set({"durum": islem});

    dbRef.child("Aileler/$_aileKodu/Gecmis").push().set({
      "uid": user!.uid,
      "islemDetay": islem == 'ACIK' ? 'kapıyı açtı' : 'kapıyı kilitledi',
      "islem": "$_isim kapıyı ${islem == 'ACIK' ? 'açtı' : 'kilitledi'}",
      "zaman": DateFormat('HH:mm:ss').format(DateTime.now()),
      "timestamp": ServerValue.timestamp,
    });
  }

  Future<void> _profileGit() async {
    Navigator.pop(context);
    final yeniIsim = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (c) => ProfilSayfasi(
          uid: user!.uid,
          isim: _isim,
          rol: _rol,
          aileKodu: _aileKodu,
        ),
      ),
    );

    if (yeniIsim != null && mounted) {
      setState(() {
        _isim = yeniIsim.toString();
        _uyelerIsimListesi[user!.uid] = _isim;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final appBarText = isDark ? Colors.white : const Color(0xFF1E293B);

    return Scaffold(
      appBar: AppBar(
        title: _aileKodu.isEmpty
            ? Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    "Yükleniyor...",
                    style: TextStyle(
                      color: appBarText,
                      fontWeight: FontWeight.w900,
                      fontSize: 18,
                    ),
                  ),
                  Icon(Icons.keyboard_arrow_down, color: appBarText),
                ],
              )
            : PopupMenuButton<String>(
                offset: const Offset(0, 50),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                ),
                child: StreamBuilder(
                  stream: dbRef.child("Aileler/$_aileKodu/aileIsmi").onValue,
                  builder: (context, snapshot) {
                    String title = "Aile";
                    if (snapshot.hasData &&
                        snapshot.data!.snapshot.value != null) {
                      title = snapshot.data!.snapshot.value.toString();
                    }
                    return Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          title,
                          style: TextStyle(
                            color: appBarText,
                            fontWeight: FontWeight.w900,
                            fontSize: 18,
                          ),
                        ),
                        Icon(Icons.keyboard_arrow_down, color: appBarText),
                      ],
                    );
                  },
                ),
                onSelected: (val) {
                  if (val == 'ekle') _davetDialog();
                },
                itemBuilder: (context) {
                  final items = <PopupMenuEntry<String>>[
                    const PopupMenuItem(
                      enabled: false,
                      child: Text(
                        "AİLE ÜYELERİ",
                        style: TextStyle(
                          fontSize: 10,
                          color: Colors.grey,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ];
                  _uyelerIsimListesi.forEach((key, name) {
                    items.add(
                      PopupMenuItem(
                        value: key,
                        child: Row(
                          children: [
                            const Icon(Icons.person, size: 18, color: Colors.grey),
                            const SizedBox(width: 10),
                            Text(name),
                          ],
                        ),
                      ),
                    );
                  });
                  items.add(const PopupMenuDivider());
                  items.add(
                    const PopupMenuItem(
                      value: 'ekle',
                      child: Row(
                        children: [
                          Icon(Icons.add_circle_outline),
                          SizedBox(width: 10),
                          Text(
                            "Üye Ekle",
                            style: TextStyle(fontWeight: FontWeight.bold),
                          ),
                        ],
                      ),
                    ),
                  );
                  return items;
                },
              ),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.sensors, color: Colors.redAccent),
            tooltip: "Deprem Simülasyonu Test",
            onPressed: _aileKodu.isEmpty
                ? null
                : () {
                    dbRef.child("Aileler/$_aileKodu/Deprem").set(true);
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content:
                            Text("Sarsıntı Algılandı! Sistem tetikleniyor..."),
                        backgroundColor: Colors.red,
                      ),
                    );
                  },
          ),
        ],
      ),
      drawer: _sistemDrawer(isDark),
      body: SingleChildScrollView(
        child: Column(
          children: [
            if (_deprem) _depremModuKarti(),
            _saglikPaneli(isDark),
            _kameraVeKontrolPaneli(isDark),
            const Padding(
              padding: EdgeInsets.only(left: 25, top: 10, bottom: 5),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  "ŞU AN EVDE OLANLAR",
                  style: TextStyle(
                    color: Colors.grey,
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                    letterSpacing: 1,
                  ),
                ),
              ),
            ),
            _evdekilerListesi(isDark),
            const Padding(
              padding: EdgeInsets.only(left: 25, top: 20, bottom: 5),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  "SON İŞLEM KAYITLARI",
                  style: TextStyle(
                    color: Colors.grey,
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                    letterSpacing: 1,
                  ),
                ),
              ),
            ),
            _gecmisLogPaneli(isDark),
            const SizedBox(height: 30),
          ],
        ),
      ),
    );
  }

  Widget _depremModuKarti() {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.red.shade900,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(color: Colors.red.withValues(alpha: 0.3), blurRadius: 15),
        ],
      ),
      child: Column(
        children: [
          const Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.warning_amber_rounded, color: Colors.white, size: 30),
              SizedBox(width: 10),
              Text(
                "DEPREM MODU AKTİF!",
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w900,
                  fontSize: 18,
                  letterSpacing: 1,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          const Text(
            "Tahliye güvenliği için kapılar otomatik açıldı.",
            style: TextStyle(color: Colors.white70, fontSize: 12),
          ),
          const SizedBox(height: 15),
          ElevatedButton(
            onPressed: () =>
                dbRef.child("Aileler/$_aileKodu/Deprem").set(false),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.white,
              foregroundColor: Colors.red.shade900,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            child: const Text(
              "TEHLİKE GEÇTİ (Sıfırla)",
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
  }

  Widget _saglikPaneli(bool isDark) {
    final cardColor = isDark ? const Color(0xFF1E293B) : Colors.white;
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
      padding: const EdgeInsets.symmetric(vertical: 15),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(color: Colors.black.withValues(alpha: 0.02), blurRadius: 10),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          _saglikOge(Icons.wifi, "Bağlantı", "Aktif", Colors.green),
          _saglikOge(Icons.battery_charging_full, "Güç", "%92", Colors.teal),
          _saglikOge(Icons.thermostat, "Sıcaklık", "24°C", Colors.orange),
        ],
      ),
    );
  }

  Widget _saglikOge(IconData ikon, String baslik, String deger, Color renk) {
    return Column(
      children: [
        Icon(ikon, color: renk, size: 22),
        const SizedBox(height: 4),
        Text(baslik, style: const TextStyle(fontSize: 10, color: Colors.grey)),
        Text(deger,
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
      ],
    );
  }

  Widget _kameraVeKontrolPaneli(bool isDark) {
    final cardColor = isDark ? const Color(0xFF1E293B) : Colors.white;
    if (_aileKodu.isEmpty) return const SizedBox();

    return StreamBuilder(
      stream: dbRef.child("Aileler/$_aileKodu/KapiDurumu").onValue,
      builder: (context, snapshot) {
        String durum = "KAPALI";
        if (snapshot.hasData && snapshot.data!.snapshot.value != null) {
          durum = (snapshot.data!.snapshot.value as Map)['durum'] ?? "KAPALI";
        }
        final acikMi = durum == "ACIK";

        return Container(
          margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 5),
          padding: const EdgeInsets.all(15),
          decoration: BoxDecoration(
            color: cardColor,
            borderRadius: BorderRadius.circular(30),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.05),
                blurRadius: 20,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: Column(
            children: [
              AspectRatio(
                aspectRatio: 16 / 9,
                child: Container(
                  decoration: BoxDecoration(
                    color: Colors.black87,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          _kameraAktif
                              ? Icons.videocam
                              : Icons.videocam_off_outlined,
                          color: Colors.white54,
                          size: 50,
                        ),
                        const SizedBox(height: 10),
                        Text(
                          _kameraAktif ? "CANLI YAYIN" : "Kamera Çevrimdışı",
                          style: const TextStyle(
                            color: Colors.white54,
                            fontSize: 12,
                            letterSpacing: 1,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              Text(
                acikMi ? "KAPI ŞU AN AÇIK" : "KAPI ŞU AN KİLİTLİ",
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1,
                  color: acikMi ? Colors.redAccent : Colors.teal,
                ),
              ),
              const SizedBox(height: 20),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 5),
                      child: ElevatedButton.icon(
                        onPressed:
                            (acikMi || _deprem) ? null : () => _kapiKontrol("ACIK"),
                        icon: const Icon(Icons.lock_open, size: 18),
                        label: const Text(
                          "KAPIYI AÇ",
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.teal,
                          foregroundColor: Colors.white,
                          disabledBackgroundColor: Colors.grey.shade300,
                          disabledForegroundColor: Colors.grey.shade500,
                          padding: const EdgeInsets.symmetric(vertical: 18),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(15),
                          ),
                        ),
                      ),
                    ),
                  ),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 5),
                      child: ElevatedButton.icon(
                        onPressed: (!acikMi || _deprem)
                            ? null
                            : () => _kapiKontrol("KAPALI"),
                        icon: const Icon(Icons.lock, size: 18),
                        label: const Text(
                          "KİLİTLE",
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: isDark
                              ? Colors.blueGrey.shade700
                              : const Color(0xFF1E293B),
                          foregroundColor: Colors.white,
                          disabledBackgroundColor: Colors.grey.shade300,
                          disabledForegroundColor: Colors.grey.shade500,
                          padding: const EdgeInsets.symmetric(vertical: 18),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(15),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _evdekilerListesi(bool isDark) {
    final cardColor = isDark ? const Color(0xFF1E293B) : Colors.white;
    if (_aileKodu.isEmpty) return const SizedBox();
    return StreamBuilder(
      stream: dbRef.child("Aileler/$_aileKodu/Evdekiler").onValue,
      builder: (c, s) {
        if (!s.hasData || s.data!.snapshot.value == null) {
          return const Padding(
            padding: EdgeInsets.all(20),
            child: Center(
              child: Text(
                "Sistem evde kimseyi tespit etmedi.",
                style: TextStyle(color: Colors.grey),
              ),
            ),
          );
        }
        final evdekiler = s.data!.snapshot.value as Map;
        return ListView.builder(
          physics: const NeverScrollableScrollPhysics(),
          shrinkWrap: true,
          padding: const EdgeInsets.symmetric(horizontal: 20),
          itemCount: evdekiler.length,
          itemBuilder: (c, i) {
            final uid = evdekiler.keys.elementAt(i);
            final kisi = evdekiler.values.elementAt(i);

            return StreamBuilder(
              stream: dbRef.child("Kullanicilar/$uid/isim").onValue,
              builder: (ctx, snap) {
                String guncelIsim = kisi['isim'] ?? "Üye";
                if (snap.hasData && snap.data!.snapshot.value != null) {
                  guncelIsim = snap.data!.snapshot.value.toString();
                }

                return Container(
                  margin: const EdgeInsets.only(bottom: 12),
                  padding: const EdgeInsets.all(15),
                  decoration: BoxDecoration(
                    color: cardColor,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: isDark ? Colors.transparent : Colors.grey.shade200,
                    ),
                  ),
                  child: Row(
                    children: [
                      Stack(
                        children: [
                          CircleAvatar(
                            radius: 22,
                            backgroundColor: isDark
                                ? Colors.black26
                                : Colors.blueGrey.shade50,
                            child:
                                const Icon(Icons.person, color: Colors.blueGrey),
                          ),
                          Positioned(
                            bottom: 0,
                            right: 0,
                            child: Container(
                              width: 12,
                              height: 12,
                              decoration: BoxDecoration(
                                color: Colors.greenAccent.shade400,
                                shape: BoxShape.circle,
                                border: Border.all(color: cardColor, width: 2),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(width: 15),
                      Expanded(
                        child: Text(
                          guncelIsim,
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          const Text(
                            "Giriş",
                            style: TextStyle(color: Colors.grey, fontSize: 10),
                          ),
                          Text(
                            kisi['saat'] ?? "--:--",
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 14,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                );
              },
            );
          },
        );
      },
    );
  }

  Widget _gecmisLogPaneli(bool isDark) {
    final cardColor = isDark ? const Color(0xFF1E293B) : Colors.white;
    if (_aileKodu.isEmpty) return const SizedBox();
    return StreamBuilder(
      stream: dbRef
          .child("Aileler/$_aileKodu/Gecmis")
          .orderByChild("timestamp")
          .limitToLast(10)
          .onValue,
      builder: (c, s) {
        if (!s.hasData || s.data!.snapshot.value == null) {
          return const Center(child: Text("Kayıt yok."));
        }
        final logs = s.data!.snapshot.value as Map;
        final list = logs.values.toList()
          ..sort((a, b) => (b['timestamp'] ?? 0).compareTo(a['timestamp'] ?? 0));

        return Container(
          margin: const EdgeInsets.symmetric(horizontal: 20),
          decoration: BoxDecoration(
            color: cardColor,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: isDark ? Colors.transparent : Colors.grey.shade200,
            ),
          ),
          child: ListView.separated(
            physics: const NeverScrollableScrollPhysics(),
            shrinkWrap: true,
            itemCount: list.length,
            separatorBuilder: (context, index) => const Divider(height: 1),
            itemBuilder: (c, i) {
              final log = list[i];
              final logUid = log['uid'] ?? "";
              final detay = log['islemDetay'] ?? "";

              if (logUid.isNotEmpty && detay.isNotEmpty) {
                return StreamBuilder(
                  stream: dbRef.child("Kullanicilar/$logUid/isim").onValue,
                  builder: (ctx, snap) {
                    String guncelIsim = "Biri";
                    if (snap.hasData && snap.data!.snapshot.value != null) {
                      guncelIsim = snap.data!.snapshot.value.toString();
                    }
                    return ListTile(
                      dense: true,
                      leading: const Icon(
                        Icons.history,
                        size: 18,
                        color: Colors.blueGrey,
                      ),
                      title: Text(
                        "$guncelIsim $detay",
                        style: const TextStyle(fontSize: 13),
                      ),
                      trailing: Text(
                        log['zaman'] ?? "",
                        style: const TextStyle(fontSize: 11, color: Colors.grey),
                      ),
                    );
                  },
                );
              }
              return ListTile(
                dense: true,
                leading: const Icon(
                  Icons.history,
                  size: 18,
                  color: Colors.blueGrey,
                ),
                title: Text(
                  log['islem'] ?? "",
                  style: const TextStyle(fontSize: 13),
                ),
                trailing: Text(
                  log['zaman'] ?? "",
                  style: const TextStyle(fontSize: 11, color: Colors.grey),
                ),
              );
            },
          ),
        );
      },
    );
  }

  Widget _sistemDrawer(bool isDark) {
    return Drawer(
      backgroundColor: isDark ? const Color(0xFF0F172A) : Colors.white,
      child: Column(
        children: [
          UserAccountsDrawerHeader(
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF1E293B) : Colors.white,
            ),
            currentAccountPicture: const CircleAvatar(
              backgroundColor: Color(0xFF38BDF8),
              child: Icon(Icons.person, color: Colors.white, size: 35),
            ),
            accountName: Text(
              _isim,
              style: TextStyle(
                color: isDark ? Colors.white : const Color(0xFF1E293B),
                fontWeight: FontWeight.w900,
                fontSize: 18,
              ),
            ),
            accountEmail: Text(
              "Rol: $_rol",
              style: const TextStyle(
                color: Colors.grey,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          ListTile(
            leading: const Icon(Icons.person_outline),
            title: const Text("Profilim"),
            onTap: _profileGit,
          ),
          ListTile(
            leading: const Icon(Icons.settings_outlined),
            title: const Text("Sistem Ayarları"),
            onTap: () {
              Navigator.pop(context);
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (c) => SistemAyarlariSayfasi(aileKodu: _aileKodu),
                ),
              );
            },
          ),
          ListTile(
            leading: const Icon(Icons.family_restroom_outlined),
            title: const Text("Aile Ayarları"),
            onTap: () {
              Navigator.pop(context);
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (c) => AileAyarlariSayfasi(
                    aileKodu: _aileKodu,
                    currentUid: user!.uid,
                    benimRolum: _rol,
                  ),
                ),
              );
            },
          ),
          const Spacer(),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.info_outline),
            title: const Text("Hakkımızda"),
            onTap: () {
              Navigator.pop(context);
              Navigator.push(
                context,
                MaterialPageRoute(builder: (c) => const HakkimizdaSayfasi()),
              );
            },
          ),
          ListTile(
            leading: const Icon(Icons.logout, color: Colors.redAccent),
            title: const Text(
              "Çıkış Yap",
              style: TextStyle(
                color: Colors.redAccent,
                fontWeight: FontWeight.bold,
              ),
            ),
            onTap: () async {
              await FirebaseAuth.instance.signOut();
              if (!mounted) return;
              Navigator.pushReplacement(
                context,
                MaterialPageRoute(builder: (c) => const GirisEkrani()),
              );
            },
          ),
          const SizedBox(height: 20),
        ],
      ),
    );
  }

  void _davetDialog() {
    showDialog(
      context: context,
      builder: (c) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(25)),
        contentPadding: const EdgeInsets.all(30),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.group_add_outlined, size: 60),
            const SizedBox(height: 15),
            const Text(
              "Davet Kodu",
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 15),
            Text(
              _aileKodu,
              style: const TextStyle(
                fontSize: 36,
                fontWeight: FontWeight.w900,
                letterSpacing: 5,
              ),
            ),
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 20),
              child: Divider(),
            ),
            const Text(
              "veya davet linki gönder:",
              style: TextStyle(fontSize: 12, color: Colors.grey),
            ),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 10),
              decoration: BoxDecoration(
                color: Colors.blueGrey.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      "app.akillikapi.com/join/$_aileKodu",
                      style: const TextStyle(
                        fontSize: 11,
                        color: Colors.blueAccent,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  GestureDetector(
                    onTap: () {
                      Navigator.pop(context);
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text("Paylaşım menüsü açılıyor..."),
                          backgroundColor: Colors.teal,
                        ),
                      );
                    },
                    child: const Icon(Icons.share, size: 20),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
