import 'dart:math';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:intl/intl.dart';
import 'firebase_options.dart';

// TEMA YÖNETİMİ İÇİN GLOBAL BİLDİRİCİ
final ValueNotifier<ThemeMode> temaNotifier = ValueNotifier(ThemeMode.system);

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(statusBarColor: Colors.transparent));
  runApp(const AkilliKapiApp());
}

class AkilliKapiApp extends StatelessWidget {
  const AkilliKapiApp({super.key});
  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: temaNotifier,
      builder: (BuildContext context, ThemeMode currentMode, Widget? child) {
        return MaterialApp(
          debugShowCheckedModeBanner: false,
          themeMode: currentMode,
          theme: ThemeData(
            brightness: Brightness.light,
            scaffoldBackgroundColor: const Color(0xFFF5F7FA),
            primaryColor: const Color(0xFF1E293B),
            appBarTheme: const AppBarTheme(backgroundColor: Colors.white, foregroundColor: Color(0xFF1E293B), elevation: 0),
            useMaterial3: true,
            fontFamily: 'Roboto',
          ),
          darkTheme: ThemeData(
            brightness: Brightness.dark,
            scaffoldBackgroundColor: const Color(0xFF0F172A),
            primaryColor: const Color(0xFF38BDF8),
            appBarTheme: const AppBarTheme(backgroundColor: Color(0xFF1E293B), foregroundColor: Colors.white, elevation: 0),
            useMaterial3: true,
            fontFamily: 'Roboto',
            cardColor: const Color(0xFF1E293B),
          ),
          home: const SplashEkran(),
        );
      },
    );
  }
}

// --- 1. AİLE SEÇİM EKRANI ---
class AileSecimEkrani extends StatefulWidget {
  const AileSecimEkrani({super.key});
  @override
  State<AileSecimEkrani> createState() => _AileSecimEkraniState();
}

class _AileSecimEkraniState extends State<AileSecimEkrani> {
  final _kodC = TextEditingController();
  final dbRef = FirebaseDatabase.instance.ref();
  final user = FirebaseAuth.instance.currentUser;

  void _aileOlustur() async {
    if (user == null) return;
    String yeniKod = Random().nextInt(900000).toString().padLeft(6, '0');
    final snap = await dbRef.child("Kullanicilar/${user!.uid}/isim").get();
    String isim = snap.value?.toString() ?? "Yeni";

    await dbRef.child("Aileler/$yeniKod").set({"aileIsmi": "$isim Ailesi"});
    await dbRef.child("Kullanicilar/${user!.uid}").update({"aileKodu": yeniKod, "rol": "Yönetici"});
    await dbRef.child("Aileler/$yeniKod/Uyeler/${user!.uid}").set(true);

    if (!mounted) return;
    Navigator.pushReplacement(context, MaterialPageRoute(builder: (c) => const AnaEkran()));
  }

  void _aileyeKatil() async {
    if (user == null) return;
    String kod = _kodC.text.trim();
    if (kod.length < 6) return;
    final snap = await dbRef.child("Aileler/$kod").get();
    if (snap.exists) {
      await dbRef.child("Kullanicilar/${user!.uid}").update({"aileKodu": kod});
      await dbRef.child("Aileler/$kod/Uyeler/${user!.uid}").set(true);
      if (!mounted) return;
      Navigator.pushReplacement(context, MaterialPageRoute(builder: (c) => const AnaEkran()));
    } else {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Geçersiz Aile Kodu!")));
    }
  }

  @override
  Widget build(BuildContext context) {
    bool isDark = Theme.of(context).brightness == Brightness.dark;
    Color textColor = isDark ? Colors.white : const Color(0xFF1E293B);

    return Scaffold(
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(35.0),
          child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
            Icon(Icons.home_max_outlined, size: 90, color: textColor),
            const SizedBox(height: 25),
            Text("EVİNİZİ KURUN", style: TextStyle(fontSize: 26, fontWeight: FontWeight.w900, color: textColor)),
            const SizedBox(height: 50),
            ElevatedButton(onPressed: _aileOlustur, style: ElevatedButton.styleFrom(backgroundColor: isDark ? const Color(0xFF38BDF8) : const Color(0xFF1E293B), foregroundColor: isDark ? Colors.black : Colors.white, minimumSize: const Size(double.infinity, 60)), child: const Text("YENİ AİLE AĞI OLUŞTUR (Yönetici)")),
            const Padding(padding: EdgeInsets.symmetric(vertical: 25), child: Text("VEYA", style: TextStyle(fontWeight: FontWeight.bold, color: Colors.grey))),
            TextField(controller: _kodC, decoration: InputDecoration(labelText: "6 Haneli Davet Kodu", filled: true, border: OutlineInputBorder(borderRadius: BorderRadius.circular(15), borderSide: BorderSide.none))),
            const SizedBox(height: 15),
            ElevatedButton(onPressed: _aileyeKatil, style: ElevatedButton.styleFrom(minimumSize: const Size(double.infinity, 60)), child: const Text("AİLEYE KATIL")),
          ]),
        ),
      ),
    );
  }
}

// --- 2. ANA EKRAN ---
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

  @override
  void initState() {
    super.initState();
    _ilkKurulum();
  }

  void _ilkKurulum() async {
    if (user == null) return;

    dbRef.child("Kullanicilar/${user!.uid}").onValue.listen((event) async {
      if (event.snapshot.exists && mounted) {
        final data = event.snapshot.value as Map;
        setState(() {
          _rol = data['rol'] ?? "Üye";
          _aileKodu = data['aileKodu'] ?? "";
          _isim = data['isim'] ?? "Üye";
        });

        if (_aileKodu.isNotEmpty) {
          dbRef.child("Aileler/$_aileKodu/Uyeler").onValue.listen((snap) {
            if (snap.snapshot.exists && mounted) {
              Map uyeler = snap.snapshot.value as Map;
              for (String uid in uyeler.keys) {
                dbRef.child("Kullanicilar/$uid/isim").onValue.listen((nameSnap) {
                  if (nameSnap.snapshot.exists && mounted) {
                    setState(() {
                      _uyelerIsimListesi[uid] = nameSnap.snapshot.value.toString();
                    });
                  }
                });
              }
            }
          });
        }
      }
    });

    _depremDinle();
  }

  void _depremDinle() {
    dbRef.child("Deprem").onValue.listen((e) {
      if (mounted) {
        setState(() {
          _deprem = e.snapshot.value == true;
          if (_deprem) {
            dbRef.child("KapiDurumu").set({"durum": "ACIK"});
          }
        });
      }
    });
  }

  void _kapiKontrol(String islem) {
    if (user == null) return;
    dbRef.child("KapiDurumu").set({"durum": islem});

    dbRef.child("Aileler/$_aileKodu/Gecmis").push().set({
      "uid": user!.uid,
      "islemDetay": islem == 'ACIK' ? 'kapıyı açtı' : 'kapıyı kilitledi',
      "islem": "$_isim kapıyı ${islem == 'ACIK' ? 'açtı' : 'kilitledi'}",
      "zaman": DateFormat('HH:mm:ss').format(DateTime.now()),
      "timestamp": ServerValue.timestamp
    });
  }

  void _profileGit() async {
    Navigator.pop(context);
    final yeniIsim = await Navigator.push(context, MaterialPageRoute(builder: (c) => ProfilSayfasi(uid: user!.uid, isim: _isim, rol: _rol, aileKodu: _aileKodu)));

    if (yeniIsim != null && mounted) {
      setState(() {
        _isim = yeniIsim.toString();
        _uyelerIsimListesi[user!.uid] = _isim;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    bool isDark = Theme.of(context).brightness == Brightness.dark;
    Color appBarText = isDark ? Colors.white : const Color(0xFF1E293B);

    return Scaffold(
      appBar: AppBar(
        title: _aileKodu.isEmpty
            ? Row(mainAxisSize: MainAxisSize.min, children: [Text("Yükleniyor...", style: TextStyle(color: appBarText, fontWeight: FontWeight.w900, fontSize: 18)), Icon(Icons.keyboard_arrow_down, color: appBarText)])
            : PopupMenuButton<String>(
          offset: const Offset(0, 50),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          child: StreamBuilder(
              stream: dbRef.child("Aileler/$_aileKodu/aileIsmi").onValue,
              builder: (context, snapshot) {
                String title = "Aile";
                if (snapshot.hasData && snapshot.data!.snapshot.value != null) {
                  title = snapshot.data!.snapshot.value.toString();
                }
                return Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(title, style: TextStyle(color: appBarText, fontWeight: FontWeight.w900, fontSize: 18)),
                    Icon(Icons.keyboard_arrow_down, color: appBarText),
                  ],
                );
              }
          ),
          onSelected: (val) { if (val == 'ekle') _davetDialog(); },
          itemBuilder: (context) {
            List<PopupMenuEntry<String>> items = [
              const PopupMenuItem(enabled: false, child: Text("AİLE ÜYELERİ", style: TextStyle(fontSize: 10, color: Colors.grey, fontWeight: FontWeight.bold)))
            ];
            _uyelerIsimListesi.forEach((key, name) {
              items.add(PopupMenuItem(value: key, child: Row(children: [const Icon(Icons.person, size: 18, color: Colors.grey), const SizedBox(width: 10), Text(name)])));
            });
            items.add(const PopupMenuDivider());
            items.add(const PopupMenuItem(value: 'ekle', child: Row(children: [Icon(Icons.add_circle_outline), SizedBox(width: 10), Text("Üye Ekle", style: TextStyle(fontWeight: FontWeight.bold))])));
            return items;
          },
        ),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.sensors, color: Colors.redAccent),
            tooltip: "Deprem Simülasyonu Test",
            onPressed: () {
              dbRef.child("Deprem").set(true);
              ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Sarsıntı Algılandı! Sistem tetikleniyor..."), backgroundColor: Colors.red));
            },
          )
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
              child: Align(alignment: Alignment.centerLeft, child: Text("ŞU AN EVDE OLANLAR", style: TextStyle(color: Colors.grey, fontWeight: FontWeight.bold, fontSize: 12, letterSpacing: 1))),
            ),
            _evdekilerListesi(isDark),
            const Padding(
              padding: EdgeInsets.only(left: 25, top: 20, bottom: 5),
              child: Align(alignment: Alignment.centerLeft, child: Text("SON İŞLEM KAYITLARI", style: TextStyle(color: Colors.grey, fontWeight: FontWeight.bold, fontSize: 12, letterSpacing: 1))),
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
      decoration: BoxDecoration(color: Colors.red.shade900, borderRadius: BorderRadius.circular(20), boxShadow: [BoxShadow(color: Colors.red.withValues(alpha: 0.3), blurRadius: 15)]),
      child: Column(
        children: [
          const Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.warning_amber_rounded, color: Colors.white, size: 30),
              SizedBox(width: 10),
              Text("DEPREM MODU AKTİF!", style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 18, letterSpacing: 1)),
            ],
          ),
          const SizedBox(height: 10),
          const Text("Tahliye güvenliği için kapılar otomatik açıldı.", style: TextStyle(color: Colors.white70, fontSize: 12)),
          const SizedBox(height: 15),
          ElevatedButton(
            onPressed: () => dbRef.child("Deprem").set(false),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.white, foregroundColor: Colors.red.shade900, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))),
            child: const Text("TEHLİKE GEÇTİ (Sıfırla)", style: TextStyle(fontWeight: FontWeight.bold)),
          )
        ],
      ),
    );
  }

  Widget _saglikPaneli(bool isDark) {
    Color cardColor = isDark ? const Color(0xFF1E293B) : Colors.white;
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
      padding: const EdgeInsets.symmetric(vertical: 15),
      decoration: BoxDecoration(color: cardColor, borderRadius: BorderRadius.circular(20), boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.02), blurRadius: 10)]),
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
        Text(deger, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
      ],
    );
  }

  Widget _kameraVeKontrolPaneli(bool isDark) {
    Color cardColor = isDark ? const Color(0xFF1E293B) : Colors.white;
    return StreamBuilder(
        stream: dbRef.child("KapiDurumu").onValue,
        builder: (context, snapshot) {
          String durum = "KAPALI";
          if (snapshot.hasData && snapshot.data!.snapshot.value != null) {
            durum = (snapshot.data!.snapshot.value as Map)['durum'] ?? "KAPALI";
          }
          bool acikMi = durum == "ACIK";

          return Container(
            margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 5),
            padding: const EdgeInsets.all(15),
            decoration: BoxDecoration(color: cardColor, borderRadius: BorderRadius.circular(30), boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 20, offset: const Offset(0, 10))]),
            child: Column(
              children: [
                AspectRatio(
                  aspectRatio: 16 / 9,
                  child: Container(
                    decoration: BoxDecoration(color: Colors.black87, borderRadius: BorderRadius.circular(20)),
                    child: Stack(
                      children: [
                        Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(_kameraAktif ? Icons.videocam : Icons.videocam_off_outlined, color: Colors.white54, size: 50),
                              const SizedBox(height: 10),
                              Text(_kameraAktif ? "CANLI YAYIN" : "Kamera Çevrimdışı", style: const TextStyle(color: Colors.white54, fontSize: 12, letterSpacing: 1)),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                Text(acikMi ? "KAPI ŞU AN AÇIK" : "KAPI ŞU AN KİLİTLİ", style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900, letterSpacing: 1, color: acikMi ? Colors.redAccent : Colors.teal)),
                const SizedBox(height: 20),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 5),
                        child: ElevatedButton.icon(
                          onPressed: (acikMi || _deprem) ? null : () => _kapiKontrol("ACIK"),
                          icon: const Icon(Icons.lock_open, size: 18),
                          label: const Text("KAPIYI AÇ", style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                          style: ElevatedButton.styleFrom(backgroundColor: Colors.teal, foregroundColor: Colors.white, disabledBackgroundColor: Colors.grey.shade300, disabledForegroundColor: Colors.grey.shade500, padding: const EdgeInsets.symmetric(vertical: 18), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15))),
                        ),
                      ),
                    ),
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 5),
                        child: ElevatedButton.icon(
                          onPressed: (!acikMi || _deprem) ? null : () => _kapiKontrol("KAPALI"),
                          icon: const Icon(Icons.lock, size: 18),
                          label: const Text("KİLİTLE", style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                          style: ElevatedButton.styleFrom(backgroundColor: isDark ? Colors.blueGrey.shade700 : const Color(0xFF1E293B), foregroundColor: Colors.white, disabledBackgroundColor: Colors.grey.shade300, disabledForegroundColor: Colors.grey.shade500, padding: const EdgeInsets.symmetric(vertical: 18), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15))),
                        ),
                      ),
                    ),
                  ],
                )
              ],
            ),
          );
        }
    );
  }

  Widget _evdekilerListesi(bool isDark) {
    Color cardColor = isDark ? const Color(0xFF1E293B) : Colors.white;
    if (_aileKodu.isEmpty) return const SizedBox();
    return StreamBuilder(
      stream: dbRef.child("Aileler/$_aileKodu/Evdekiler").onValue,
      builder: (c, s) {
        if (!s.hasData || s.data!.snapshot.value == null) {
          return const Padding(padding: EdgeInsets.all(20), child: Center(child: Text("Sistem evde kimseyi tespit etmedi.", style: TextStyle(color: Colors.grey))));
        }
        Map evdekiler = s.data!.snapshot.value as Map;
        return ListView.builder(
          physics: const NeverScrollableScrollPhysics(),
          shrinkWrap: true,
          padding: const EdgeInsets.symmetric(horizontal: 20),
          itemCount: evdekiler.length,
          itemBuilder: (c, i) {
            String uid = evdekiler.keys.elementAt(i);
            var kisi = evdekiler.values.elementAt(i);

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
                    decoration: BoxDecoration(color: cardColor, borderRadius: BorderRadius.circular(20), border: Border.all(color: isDark ? Colors.transparent : Colors.grey.shade200)),
                    child: Row(
                      children: [
                        Stack(
                          children: [
                            CircleAvatar(radius: 22, backgroundColor: isDark ? Colors.black26 : Colors.blueGrey.shade50, child: const Icon(Icons.person, color: Colors.blueGrey)),
                            Positioned(bottom: 0, right: 0, child: Container(width: 12, height: 12, decoration: BoxDecoration(color: Colors.greenAccent.shade400, shape: BoxShape.circle, border: Border.all(color: cardColor, width: 2)))),
                          ],
                        ),
                        const SizedBox(width: 15),
                        Expanded(child: Text(guncelIsim, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16))),
                        Column(crossAxisAlignment: CrossAxisAlignment.end, children: [const Text("Giriş", style: TextStyle(color: Colors.grey, fontSize: 10)), Text(kisi['saat'] ?? "--:--", style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14))]),
                      ],
                    ),
                  );
                }
            );
          },
        );
      },
    );
  }

  Widget _gecmisLogPaneli(bool isDark) {
    Color cardColor = isDark ? const Color(0xFF1E293B) : Colors.white;
    if (_aileKodu.isEmpty) return const SizedBox();
    return StreamBuilder(
      stream: dbRef.child("Aileler/$_aileKodu/Gecmis").orderByChild("timestamp").limitToLast(10).onValue,
      builder: (c, s) {
        if (!s.hasData || s.data!.snapshot.value == null) return const Center(child: Text("Kayıt yok."));
        Map logs = s.data!.snapshot.value as Map;
        var list = logs.values.toList()..sort((a,b) => b['timestamp'].compareTo(a['timestamp']));

        return Container(
          margin: const EdgeInsets.symmetric(horizontal: 20),
          decoration: BoxDecoration(color: cardColor, borderRadius: BorderRadius.circular(20), border: Border.all(color: isDark ? Colors.transparent : Colors.grey.shade200)),
          child: ListView.separated(
            physics: const NeverScrollableScrollPhysics(),
            shrinkWrap: true,
            itemCount: list.length,
            separatorBuilder: (context, index) => const Divider(height: 1),
            itemBuilder: (c, i) {
              var log = list[i];
              String logUid = log['uid'] ?? "";
              String detay = log['islemDetay'] ?? "";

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
                          leading: const Icon(Icons.history, size: 18, color: Colors.blueGrey),
                          title: Text("$guncelIsim $detay", style: const TextStyle(fontSize: 13)),
                          trailing: Text(log['zaman'], style: const TextStyle(fontSize: 11, color: Colors.grey))
                      );
                    }
                );
              } else {
                return ListTile(
                    dense: true,
                    leading: const Icon(Icons.history, size: 18, color: Colors.blueGrey),
                    title: Text(log['islem'] ?? "", style: const TextStyle(fontSize: 13)),
                    trailing: Text(log['zaman'] ?? "", style: const TextStyle(fontSize: 11, color: Colors.grey))
                );
              }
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
            decoration: BoxDecoration(color: isDark ? const Color(0xFF1E293B) : Colors.white),
            currentAccountPicture: const CircleAvatar(backgroundColor: Color(0xFF38BDF8), child: Icon(Icons.person, color: Colors.white, size: 35)),
            accountName: Text(_isim, style: TextStyle(color: isDark ? Colors.white : const Color(0xFF1E293B), fontWeight: FontWeight.w900, fontSize: 18)),
            accountEmail: Text("Rol: $_rol", style: const TextStyle(color: Colors.grey, fontWeight: FontWeight.bold)),
          ),
          ListTile(leading: const Icon(Icons.person_outline), title: const Text("Profilim"), onTap: _profileGit),
          ListTile(leading: const Icon(Icons.settings_outlined), title: const Text("Sistem Ayarları"), onTap: () { Navigator.pop(context); Navigator.push(context, MaterialPageRoute(builder: (c) => const SistemAyarlariSayfasi())); }),
          ListTile(leading: const Icon(Icons.family_restroom_outlined), title: const Text("Aile Ayarları"), onTap: () { Navigator.pop(context); Navigator.push(context, MaterialPageRoute(builder: (c) => AileAyarlariSayfasi(aileKodu: _aileKodu, currentUid: user!.uid, benimRolum: _rol))); }),
          const Spacer(),
          const Divider(),
          ListTile(leading: const Icon(Icons.info_outline), title: const Text("Hakkımızda"), onTap: () { Navigator.pop(context); Navigator.push(context, MaterialPageRoute(builder: (c) => const HakkimizdaSayfasi())); }),
          ListTile(
            leading: const Icon(Icons.logout, color: Colors.redAccent),
            title: const Text("Çıkış Yap", style: TextStyle(color: Colors.redAccent, fontWeight: FontWeight.bold)),
            onTap: () async {
              await FirebaseAuth.instance.signOut();
              if (!mounted) return;
              Navigator.pushReplacement(context, MaterialPageRoute(builder: (c) => const GirisEkrani()));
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
            const Text("Davet Kodu", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 15),
            Text(_aileKodu, style: const TextStyle(fontSize: 36, fontWeight: FontWeight.w900, letterSpacing: 5)),
            const Padding(padding: EdgeInsets.symmetric(vertical: 20), child: Divider()),
            const Text("veya davet linki gönder:", style: TextStyle(fontSize: 12, color: Colors.grey)),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 10),
              decoration: BoxDecoration(color: Colors.blueGrey.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(10)),
              child: Row(
                children: [
                  Expanded(child: Text("app.akillikapi.com/join/$_aileKodu", style: const TextStyle(fontSize: 11, color: Colors.blueAccent), overflow: TextOverflow.ellipsis)),
                  GestureDetector(
                    onTap: () {
                      Navigator.pop(context);
                      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Paylaşım menüsü açılıyor..."), backgroundColor: Colors.teal));
                    },
                    child: const Icon(Icons.share, size: 20),
                  )
                ],
              ),
            )
          ],
        ),
      ),
    );
  }
}

// --- 3. YENİ SAYFALAR ---

class ProfilSayfasi extends StatefulWidget {
  final String uid;
  final String isim;
  final String rol;
  final String aileKodu;
  const ProfilSayfasi({super.key, required this.uid, required this.isim, required this.rol, required this.aileKodu});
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

  void _fotoSec() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (context) => Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text("Fotoğraf Kaynağı Seçin", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
            const SizedBox(height: 20),
            ListTile(leading: const Icon(Icons.photo_library), title: const Text("Galeriden Seç"), onTap: () { Navigator.pop(context); ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Galeri açılıyor..."), backgroundColor: Colors.teal)); }),
            ListTile(leading: const Icon(Icons.camera_alt), title: const Text("Kamera ile Çek"), onTap: () { Navigator.pop(context); ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Kamera açılıyor..."), backgroundColor: Colors.teal)); }),
          ],
        ),
      ),
    );
  }

  void _isimKaydet() async {
    await FirebaseDatabase.instance.ref().child("Kullanicilar/${widget.uid}").update({"isim": _isimC.text});

    if (widget.rol == "Yönetici") {
      await FirebaseDatabase.instance.ref().child("Aileler/${widget.aileKodu}").update({"aileIsmi": "${_isimC.text} Ailesi"});
    }

    if(!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("İsim başarıyla güncellendi!"), backgroundColor: Colors.green));
    Navigator.pop(context, _isimC.text);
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
                const CircleAvatar(radius: 60, backgroundColor: Colors.blueGrey, child: Icon(Icons.person, size: 60, color: Colors.white)),
                Positioned(bottom: 0, right: 0, child: GestureDetector(onTap: _fotoSec, child: Container(padding: const EdgeInsets.all(8), decoration: BoxDecoration(color: Colors.teal, shape: BoxShape.circle, border: Border.all(color: Colors.white, width: 3)), child: const Icon(Icons.camera_alt, size: 20, color: Colors.white)))),
              ],
            ),
          ),
          const SizedBox(height: 40),
          TextField(controller: _isimC, decoration: const InputDecoration(labelText: "İsim Soyisim", border: OutlineInputBorder())),
          const SizedBox(height: 15),
          ElevatedButton(onPressed: _isimKaydet, style: ElevatedButton.styleFrom(minimumSize: const Size(double.infinity, 50), backgroundColor: const Color(0xFF1E293B), foregroundColor: Colors.white), child: const Text("KAYDET")),
          const Divider(height: 60),
          const Text("Mevcut Rolünüz", style: TextStyle(fontWeight: FontWeight.bold, color: Colors.grey)),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(15),
            decoration: BoxDecoration(color: Colors.blueGrey.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(10)),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(widget.rol, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                if (widget.rol == "Yönetici")
                  const Row(children: [Icon(Icons.verified, color: Colors.teal, size: 18), SizedBox(width: 5), Text("Sistem Yöneticisi", style: TextStyle(color: Colors.teal, fontWeight: FontWeight.bold))])
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class SistemAyarlariSayfasi extends StatelessWidget {
  const SistemAyarlariSayfasi({super.key});
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Sistem Ayarları")),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const Text("TEMA SEÇİMİ", style: TextStyle(fontWeight: FontWeight.bold, color: Colors.grey)),
          const SizedBox(height: 10),
          ValueListenableBuilder<ThemeMode>(
              valueListenable: temaNotifier,
              builder: (context, currentMode, child) {
                return SegmentedButton<ThemeMode>(
                  segments: const [
                    ButtonSegment(value: ThemeMode.light, icon: Icon(Icons.light_mode), label: Text("Aydınlık")),
                    ButtonSegment(value: ThemeMode.dark, icon: Icon(Icons.dark_mode), label: Text("Karanlık")),
                    ButtonSegment(value: ThemeMode.system, icon: Icon(Icons.settings_suggest), label: Text("Otomatik")),
                  ],
                  selected: {currentMode},
                  onSelectionChanged: (Set<ThemeMode> newSelection) {
                    temaNotifier.value = newSelection.first;
                  },
                  style: SegmentedButton.styleFrom(
                    backgroundColor: Colors.white,
                    selectedForegroundColor: Colors.white,
                    selectedBackgroundColor: const Color(0xFF1E293B),
                  ),
                );
              }
          ),
          const SizedBox(height: 40),
          const Text("ACİL DURUM TESTİ", style: TextStyle(fontWeight: FontWeight.bold, color: Colors.grey)),
          const SizedBox(height: 10),
          Card(
            child: ListTile(
              leading: const Icon(Icons.warning, color: Colors.red),
              title: const Text("Deprem Simülasyonu"),
              subtitle: const Text("Tüm cihazlarda deprem alarmını tetikler."),
              trailing: ElevatedButton(
                style: ElevatedButton.styleFrom(backgroundColor: Colors.red, foregroundColor: Colors.white),
                onPressed: () {
                  FirebaseDatabase.instance.ref().child("Deprem").set(true);
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Deprem simülasyonu tetiklendi!"), backgroundColor: Colors.red));
                },
                child: const Text("TEST ET"),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class AileAyarlariSayfasi extends StatefulWidget {
  final String aileKodu;
  final String currentUid;
  final String benimRolum;
  const AileAyarlariSayfasi({super.key, required this.aileKodu, required this.currentUid, required this.benimRolum});
  @override
  State<AileAyarlariSayfasi> createState() => _AileAyarlariSayfasiState();
}
class _AileAyarlariSayfasiState extends State<AileAyarlariSayfasi> {
  final dbRef = FirebaseDatabase.instance.ref();

  int _rolSirasi(String rol) {
    if(rol == "Yönetici") return 1;
    if(rol == "Eş") return 2;
    if(rol == "Çocuk") return 3;
    return 4;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Aile Ayarları")),
      body: StreamBuilder(
        stream: dbRef.child("Aileler/${widget.aileKodu}/Uyeler").onValue,
        builder: (c, s) {
          if (!s.hasData || s.data!.snapshot.value == null) return const Center(child: Text("Üye yok."));
          Map uyeler = s.data!.snapshot.value as Map;

          return FutureBuilder(
              future: Future.wait(uyeler.keys.map((uid) async {
                final snap = await dbRef.child("Kullanicilar/$uid").get();
                return {"uid": uid, "data": snap.value as Map? ?? {}};
              })),
              builder: (context, AsyncSnapshot<List<Map>> snap) {
                if (!snap.hasData) return const Center(child: CircularProgressIndicator());

                List<Map> tumUyeler = snap.data!;
                Map? ben = tumUyeler.where((e) => e['uid'] == widget.currentUid).firstOrNull;
                List<Map> digerleri = tumUyeler.where((e) => e['uid'] != widget.currentUid).toList();
                digerleri.sort((a, b) => _rolSirasi(a['data']['rol'] ?? "").compareTo(_rolSirasi(b['data']['rol'] ?? "")));

                return ListView(
                  padding: const EdgeInsets.all(20),
                  children: [
                    const Text("SİZİN PROFİLİNİZ", style: TextStyle(fontWeight: FontWeight.bold, color: Colors.grey, fontSize: 12)),
                    const SizedBox(height: 10),
                    if (ben != null)
                      Card(
                        color: const Color(0xFF1E293B),
                        child: ListTile(
                          leading: const CircleAvatar(backgroundColor: Colors.white, child: Icon(Icons.person, color: Color(0xFF1E293B))),
                          title: Text(ben['data']['isim'] ?? "", style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.white)),
                          subtitle: Text(ben['data']['rol'] ?? "Üye", style: const TextStyle(color: Colors.tealAccent)),
                        ),
                      ),

                    const SizedBox(height: 30),
                    const Text("DİĞER AİLE ÜYELERİ", style: TextStyle(fontWeight: FontWeight.bold, color: Colors.grey, fontSize: 12)),
                    const SizedBox(height: 10),
                    ...digerleri.map((uye) {
                      return Card(
                        margin: const EdgeInsets.only(bottom: 10),
                        child: ListTile(
                          leading: CircleAvatar(backgroundColor: Colors.blueGrey.shade100, child: const Icon(Icons.person, color: Colors.blueGrey)),
                          title: Text(uye['data']['isim'] ?? "", style: const TextStyle(fontWeight: FontWeight.bold)),
                          subtitle: Text(uye['data']['rol'] ?? "Üye", style: const TextStyle(color: Colors.grey, fontSize: 12)),
                          trailing: const Icon(Icons.settings, size: 20, color: Colors.blueGrey),
                          onTap: () => Navigator.push(context, MaterialPageRoute(builder: (c) => UyeAyarlariSayfasi(uid: uye['uid'], isim: uye['data']['isim'] ?? "", rol: uye['data']['rol'] ?? "", aileKodu: widget.aileKodu, benimRolum: widget.benimRolum))),
                        ),
                      );
                    }),

                    const SizedBox(height: 40),
                    ElevatedButton.icon(
                      onPressed: () async {
                        if (widget.benimRolum == "Yönetici") {
                          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Sistem Yöneticisi aileden ayrılamaz. Lütfen sistemi sıfırlayın.")));
                          return;
                        }
                        await dbRef.child("Aileler/${widget.aileKodu}/Uyeler/${widget.currentUid}").remove();
                        await dbRef.child("Kullanicilar/${widget.currentUid}").update({"aileKodu": null});
                        if (!mounted) return;
                        Navigator.pushAndRemoveUntil(context, MaterialPageRoute(builder: (c) => const SplashEkran()), (route) => false);
                      },
                      icon: const Icon(Icons.exit_to_app),
                      label: const Text("AİLEDEN AYRIL"),
                      style: ElevatedButton.styleFrom(backgroundColor: Colors.red.shade50, foregroundColor: Colors.red, minimumSize: const Size(double.infinity, 50), elevation: 0),
                    )
                  ],
                );
              }
          );
        },
      ),
    );
  }
}

class UyeAyarlariSayfasi extends StatefulWidget {
  final String uid;
  final String isim;
  final String rol;
  final String aileKodu;
  final String benimRolum;
  const UyeAyarlariSayfasi({super.key, required this.uid, required this.isim, required this.rol, required this.aileKodu, required this.benimRolum});
  @override
  State<UyeAyarlariSayfasi> createState() => _UyeAyarlariSayfasiState();
}
class _UyeAyarlariSayfasiState extends State<UyeAyarlariSayfasi> {
  bool _bildirimAcik = true;
  String _seciliSes = "Varsayılan Ses";
  TimeOfDay? _baslangicSaati;
  TimeOfDay? _bitisSaati;

  late String _guncelRol;

  @override
  void initState() {
    super.initState();
    _guncelRol = widget.rol;
  }

  void _sesOnizlemeOynat(String sesAdi) {
    HapticFeedback.vibrate();
    ScaffoldMessenger.of(context).clearSnackBars();
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Row(children: [const Icon(Icons.volume_up, color: Colors.white), const SizedBox(width: 10), Text("🎵 $sesAdi çalınıyor...")]),
      backgroundColor: Colors.teal,
      duration: const Duration(seconds: 1),
    ));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text("${widget.isim} Ayarları")),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Container(
            padding: const EdgeInsets.all(15),
            decoration: BoxDecoration(color: Colors.blueGrey.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(15)),
            child: Row(
              children: [
                const CircleAvatar(radius: 25, child: Icon(Icons.person)),
                const SizedBox(width: 15),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(widget.isim, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),

                    if (widget.benimRolum == "Yönetici" && _guncelRol != "Yönetici")
                      DropdownButtonFormField<String>(
                        initialValue: _guncelRol,
                        icon: const Icon(Icons.edit, size: 16, color: Colors.teal),
                        decoration: const InputDecoration(isDense: true, contentPadding: EdgeInsets.zero, border: InputBorder.none),
                        style: const TextStyle(color: Colors.teal, fontWeight: FontWeight.bold, fontSize: 14),
                        items: ["Eş", "Çocuk", "Akraba", "Misafir"].map((r) => DropdownMenuItem(value: r, child: Text(r))).toList(),
                        onChanged: (val) async {
                          if (val != null) {
                            setState(() => _guncelRol = val);
                            await FirebaseDatabase.instance.ref().child("Kullanicilar/${widget.uid}").update({"rol": val});
                            if (!mounted) return;
                            ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Kullanıcı yetkileri güncellendi!")));
                          }
                        },
                      )
                    else
                      Text("Rol: $_guncelRol", style: const TextStyle(color: Colors.teal, fontWeight: FontWeight.bold)),
                  ]),
                ),
              ],
            ),
          ),
          const SizedBox(height: 30),
          SwitchListTile(
            title: const Text("Bildirimlerini Al"),
            subtitle: Text("Kamera ${widget.isim} kişisini tanıdığında bildirim al."),
            value: _bildirimAcik,
            onChanged: (val) => setState(() => _bildirimAcik = val),
          ),
          const Divider(),
          ListTile(
            title: const Text("Sadece Belirli Saatlerde Bildir"),
            subtitle: Text(_baslangicSaati == null ? "Saat kuralı yok." : "${_baslangicSaati!.format(context)} - ${_bitisSaati!.format(context)} arası giriş/çıkış yaparsa bildir."),
            trailing: const Icon(Icons.schedule),
            onTap: () async {
              TimeOfDay? bas = await showTimePicker(context: context, initialTime: const TimeOfDay(hour: 22, minute: 0), helpText: "BAŞLANGIÇ SAATİ");
              if (bas != null && mounted) {
                TimeOfDay? bitis = await showTimePicker(context: context, initialTime: const TimeOfDay(hour: 6, minute: 0), helpText: "BİTİŞ SAATİ");
                if (bitis != null && mounted) setState(() { _baslangicSaati = bas; _bitisSaati = bitis; });
              }
            },
          ),
          if (_baslangicSaati != null) TextButton(onPressed: () => setState(() { _baslangicSaati = null; _bitisSaati = null; }), child: const Text("Saat Kuralını Temizle", style: TextStyle(color: Colors.red))),
          const Divider(),
          const Padding(padding: EdgeInsets.symmetric(vertical: 10), child: Text("Kişisel Bildirim Sesi", style: TextStyle(fontWeight: FontWeight.bold))),
          DropdownButtonFormField<String>(
            initialValue: _seciliSes,
            decoration: const InputDecoration(border: OutlineInputBorder()),
            items: ["Varsayılan Ses", "Zil Sesi 1", "Kuş Sesi", "Siren"].map((String val) {
              return DropdownMenuItem(value: val, child: Text(val));
            }).toList(),
            onChanged: (val) {
              if (val != null) {
                setState(() => _seciliSes = val);
                _sesOnizlemeOynat(val);
              }
            },
          ),
          const SizedBox(height: 50),
          ElevatedButton.icon(
            onPressed: () async {
              if (widget.benimRolum != "Yönetici") {
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Sadece Sistem Yöneticisi üye atabilir.")));
                return;
              }
              if (widget.rol == "Yönetici") {
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Sistem Yöneticisi aileden atılamaz!")));
                return;
              }
              await FirebaseDatabase.instance.ref().child("Aileler/${widget.aileKodu}/Uyeler/${widget.uid}").remove();
              await FirebaseDatabase.instance.ref().child("Kullanicilar/${widget.uid}").update({"aileKodu": null});
              if (!mounted) return;
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("${widget.isim} aileden çıkarıldı.")));
            },
            icon: const Icon(Icons.person_remove),
            label: const Text("AİLEDEN AT"),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red, foregroundColor: Colors.white, minimumSize: const Size(double.infinity, 50)),
          ),
        ],
      ),
    );
  }
}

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
            const Text("AKILLI KAPI", style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900, letterSpacing: 3)),
            const Text("Versiyon 14.0.0 Real-Time Master", style: TextStyle(color: Colors.grey)),
            const SizedBox(height: 40),
            const ListTile(leading: Icon(Icons.email), title: Text("destek@akillikapi.com")),
            const ListTile(leading: Icon(Icons.phone), title: Text("+90 850 123 45 67")),
            const Divider(height: 60),
            const Text("GERİ BİLDİRİM GÖNDER", style: TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 10),
            const TextField(maxLines: 4, decoration: InputDecoration(hintText: "Düşüncelerinizi buraya yazın...", border: OutlineInputBorder())),
            const SizedBox(height: 15),
            ElevatedButton(onPressed: () { Navigator.pop(context); ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Geri bildiriminiz ulaştı, teşekkürler!"))); }, style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF1E293B), foregroundColor: Colors.white, minimumSize: const Size(double.infinity, 50)), child: const Text("GÖNDER")),
          ],
        ),
      ),
    );
  }
}

// --- GİRİŞ VE SPLASH EKRANLARI ---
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
        Navigator.pushReplacement(context, MaterialPageRoute(builder: (c) => const GirisEkrani()));
      } else {
        final snap = await FirebaseDatabase.instance.ref().child("Kullanicilar/${user.uid}/aileKodu").get();
        if (!mounted) return;
        Navigator.pushReplacement(context, MaterialPageRoute(builder: (c) => snap.exists ? const AnaEkran() : const AileSecimEkrani()));
      }
    });
  }
  @override
  Widget build(BuildContext context) { return const Scaffold(backgroundColor: Color(0xFF1E293B), body: Center(child: Text("AKILLI KAPI", style: TextStyle(color: Colors.white, letterSpacing: 4, fontWeight: FontWeight.bold)))); }
}

class GirisEkrani extends StatefulWidget {
  const GirisEkrani({super.key});
  @override
  State<GirisEkrani> createState() => _GirisEkraniState();
}
class _GirisEkraniState extends State<GirisEkrani> {
  final _m = TextEditingController(); final _s = TextEditingController(); final _n = TextEditingController();

  String _secilenRol = "Çocuk";
  final List<String> _rolSecenekleri = ["Eş", "Çocuk", "Akraba", "Misafir"];
  bool _kayit = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Center(child: SingleChildScrollView(padding: const EdgeInsets.all(40), child: Column(children: [
        const Icon(Icons.shield, size: 80, color: Color(0xFF1E293B)),
        const SizedBox(height: 20),
        Text(_kayit ? "HESAP OLUŞTUR" : "SİSTEME GİRİŞ", style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900)),
        const SizedBox(height: 40),
        if (_kayit) TextField(controller: _n, decoration: InputDecoration(labelText: "Ad Soyad", filled: true, border: OutlineInputBorder(borderRadius: BorderRadius.circular(15), borderSide: BorderSide.none))),
        if (_kayit) const SizedBox(height: 15),

        if (_kayit)
          DropdownButtonFormField<String>(
            initialValue: _secilenRol,
            decoration: InputDecoration(labelText: "Ailedeki Rolünüz", filled: true, border: OutlineInputBorder(borderRadius: BorderRadius.circular(15), borderSide: BorderSide.none)),
            items: _rolSecenekleri.map((r) => DropdownMenuItem(value: r, child: Text(r))).toList(),
            onChanged: (v) => setState(() => _secilenRol = v!),
          ),

        if (_kayit) const SizedBox(height: 15),
        TextField(controller: _m, decoration: InputDecoration(labelText: "E-posta", filled: true, border: OutlineInputBorder(borderRadius: BorderRadius.circular(15), borderSide: BorderSide.none))),
        const SizedBox(height: 15),
        TextField(controller: _s, obscureText: true, decoration: InputDecoration(labelText: "Şifre", filled: true, border: OutlineInputBorder(borderRadius: BorderRadius.circular(15), borderSide: BorderSide.none))),
        const SizedBox(height: 30),
        ElevatedButton(
          onPressed: () async {
            try {
              if (_kayit) {
                final c = await FirebaseAuth.instance.createUserWithEmailAndPassword(email: _m.text.trim(), password: _s.text.trim());
                await FirebaseDatabase.instance.ref().child("Kullanicilar/${c.user!.uid}").set({"isim": _n.text});
                if (!mounted) return;
                Navigator.pushReplacement(context, MaterialPageRoute(builder: (c) => const AileSecimEkrani()));
              } else {
                await FirebaseAuth.instance.signInWithEmailAndPassword(email: _m.text.trim(), password: _s.text.trim());
                if (!mounted) return;
                Navigator.pushReplacement(context, MaterialPageRoute(builder: (c) => const SplashEkran()));
              }
            } catch (e) { debugPrint(e.toString()); }
          },
          style: ElevatedButton.styleFrom(minimumSize: const Size(double.infinity, 55), backgroundColor: const Color(0xFF1E293B), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15))),
          child: Text(_kayit ? "KAYIT OL" : "GİRİŞ YAP", style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        ),
        TextButton(onPressed: () => setState(() => _kayit = !_kayit), child: Text(_kayit ? "Zaten hesabım var" : "Yeni Hesap Oluştur", style: const TextStyle(color: Colors.grey))),
      ]))),
    );
  }
}