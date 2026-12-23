import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'splash_ekrani.dart';

class AileAyarlariSayfasi extends StatefulWidget {
  final String aileKodu;
  final String currentUid;
  final String benimRolum;

  const AileAyarlariSayfasi({
    super.key,
    required this.aileKodu,
    required this.currentUid,
    required this.benimRolum,
  });

  @override
  State<AileAyarlariSayfasi> createState() => _AileAyarlariSayfasiState();
}

class _AileAyarlariSayfasiState extends State<AileAyarlariSayfasi> {
  final dbRef = FirebaseDatabase.instance.ref();

  int _rolSirasi(String rol) {
    if (rol == "Yönetici") return 1;
    if (rol == "Eş") return 2;
    if (rol == "Çocuk") return 3;
    return 4;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Aile Ayarları")),
      body: StreamBuilder(
        stream: dbRef.child("Aileler/${widget.aileKodu}/Uyeler").onValue,
        builder: (c, s) {
          if (!s.hasData || s.data!.snapshot.value == null) {
            return const Center(child: Text("Üye yok."));
          }
          final uyeler = s.data!.snapshot.value as Map;

          return FutureBuilder(
            future: Future.wait(
              uyeler.keys.map((uid) async {
                final snap = await dbRef.child("Kullanicilar/$uid").get();
                return {"uid": uid, "data": snap.value as Map? ?? {}};
              }),
            ),
            builder: (context, AsyncSnapshot<List<Map>> snap) {
              if (!snap.hasData) {
                return const Center(child: CircularProgressIndicator());
              }

              final tumUyeler = snap.data!;
              final ben = tumUyeler
                  .where((e) => e['uid'] == widget.currentUid)
                  .firstOrNull;
              final digerleri = tumUyeler
                  .where((e) => e['uid'] != widget.currentUid)
                  .toList()
                ..sort((a, b) => _rolSirasi(a['data']['rol'] ?? "")
                    .compareTo(_rolSirasi(b['data']['rol'] ?? "")));

              return ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  const Text(
                    "SİZİN PROFİLİNİZ",
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: Colors.grey,
                      fontSize: 12,
                    ),
                  ),
                  const SizedBox(height: 10),
                  if (ben != null)
                    Card(
                      color: const Color(0xFF1E293B),
                      child: ListTile(
                        leading: const CircleAvatar(
                          backgroundColor: Colors.white,
                          child: Icon(Icons.person, color: Color(0xFF1E293B)),
                        ),
                        title: Text(
                          ben['data']['isim'] ?? "",
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                        subtitle: Text(
                          ben['data']['rol'] ?? "Üye",
                          style: const TextStyle(color: Colors.tealAccent),
                        ),
                      ),
                    ),
                  const SizedBox(height: 30),
                  const Text(
                    "DİĞER AİLE ÜYELERİ",
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: Colors.grey,
                      fontSize: 12,
                    ),
                  ),
                  const SizedBox(height: 10),
                  ...digerleri.map((uye) {
                    return Card(
                      margin: const EdgeInsets.only(bottom: 10),
                      child: ListTile(
                        leading: CircleAvatar(
                          backgroundColor: Colors.blueGrey.shade100,
                          child:
                              const Icon(Icons.person, color: Colors.blueGrey),
                        ),
                        title: Text(
                          uye['data']['isim'] ?? "",
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        subtitle: Text(
                          uye['data']['rol'] ?? "Üye",
                          style:
                              const TextStyle(color: Colors.grey, fontSize: 12),
                        ),
                        trailing: const Icon(
                          Icons.settings,
                          size: 20,
                          color: Colors.blueGrey,
                        ),
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (c) => UyeAyarlariSayfasi(
                              uid: uye['uid'],
                              isim: uye['data']['isim'] ?? "",
                              rol: uye['data']['rol'] ?? "",
                              aileKodu: widget.aileKodu,
                              benimRolum: widget.benimRolum,
                            ),
                          ),
                        ),
                      ),
                    );
                  }),
                  const SizedBox(height: 40),
                  ElevatedButton.icon(
                    onPressed: () async {
                      if (widget.benimRolum == "Yönetici") {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text(
                              "Sistem Yöneticisi aileden ayrılamaz. Lütfen sistemi sıfırlayın.",
                            ),
                          ),
                        );
                        return;
                      }
                      await dbRef
                          .child(
                              "Aileler/${widget.aileKodu}/Uyeler/${widget.currentUid}")
                          .remove();
                      await dbRef
                          .child("Kullanicilar/${widget.currentUid}")
                          .update({"aileKodu": null});
                      if (!mounted) return;
                      Navigator.pushAndRemoveUntil(
                        context,
                        MaterialPageRoute(builder: (c) => const SplashEkran()),
                        (route) => false,
                      );
                    },
                    icon: const Icon(Icons.exit_to_app),
                    label: const Text("AİLEDEN AYRIL"),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.red.shade50,
                      foregroundColor: Colors.red,
                      minimumSize: const Size(double.infinity, 50),
                      elevation: 0,
                    ),
                  ),
                ],
              );
            },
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

  const UyeAyarlariSayfasi({
    super.key,
    required this.uid,
    required this.isim,
    required this.rol,
    required this.aileKodu,
    required this.benimRolum,
  });

  @override
  State<UyeAyarlariSayfasi> createState() => _UyeAyarlariSayfasiState();
}

class _UyeAyarlariSayfasiState extends State<UyeAyarlariSayfasi> {
  static const _roller = ["Eş", "Çocuk", "Akraba", "Misafir"];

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
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.volume_up, color: Colors.white),
            const SizedBox(width: 10),
            Text("$sesAdi çalınıyor..."),
          ],
        ),
        backgroundColor: Colors.teal,
        duration: const Duration(seconds: 1),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final dropdownDegeri =
        _roller.contains(_guncelRol) ? _guncelRol : _roller.last;

    return Scaffold(
      appBar: AppBar(title: Text("${widget.isim} Ayarları")),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Container(
            padding: const EdgeInsets.all(15),
            decoration: BoxDecoration(
              color: Colors.blueGrey.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(15),
            ),
            child: Row(
              children: [
                const CircleAvatar(radius: 25, child: Icon(Icons.person)),
                const SizedBox(width: 15),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.isim,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      if (widget.benimRolum == "Yönetici" &&
                          _guncelRol != "Yönetici")
                        DropdownButtonFormField<String>(
                          initialValue: dropdownDegeri,
                          icon: const Icon(
                            Icons.edit,
                            size: 16,
                            color: Colors.teal,
                          ),
                          decoration: const InputDecoration(
                            isDense: true,
                            contentPadding: EdgeInsets.zero,
                            border: InputBorder.none,
                          ),
                          style: const TextStyle(
                            color: Colors.teal,
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                          ),
                          items: _roller
                              .map((r) =>
                                  DropdownMenuItem(value: r, child: Text(r)))
                              .toList(),
                          onChanged: (val) async {
                            if (val != null) {
                              setState(() => _guncelRol = val);
                              await FirebaseDatabase.instance
                                  .ref()
                                  .child("Kullanicilar/${widget.uid}")
                                  .update({"rol": val});
                              if (!mounted) return;
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text("Kullanıcı yetkileri güncellendi!"),
                                ),
                              );
                            }
                          },
                        )
                      else
                        Text(
                          "Rol: $_guncelRol",
                          style: const TextStyle(
                            color: Colors.teal,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 30),
          SwitchListTile(
            title: const Text("Bildirimlerini Al"),
            subtitle:
                Text("Kamera ${widget.isim} kişisini tanıdığında bildirim al."),
            value: _bildirimAcik,
            onChanged: (val) => setState(() => _bildirimAcik = val),
          ),
          const Divider(),
          ListTile(
            title: const Text("Sadece Belirli Saatlerde Bildir"),
            subtitle: Text(
              _baslangicSaati == null
                  ? "Saat kuralı yok."
                  : "${_baslangicSaati!.format(context)} - ${_bitisSaati!.format(context)} arası giriş/çıkış yaparsa bildir.",
            ),
            trailing: const Icon(Icons.schedule),
            onTap: () async {
              final bas = await showTimePicker(
                context: context,
                initialTime: const TimeOfDay(hour: 22, minute: 0),
                helpText: "BAŞLANGIÇ SAATİ",
              );
              if (bas != null && mounted) {
                final bitis = await showTimePicker(
                  context: context,
                  initialTime: const TimeOfDay(hour: 6, minute: 0),
                  helpText: "BİTİŞ SAATİ",
                );
                if (bitis != null && mounted) {
                  setState(() {
                    _baslangicSaati = bas;
                    _bitisSaati = bitis;
                  });
                }
              }
            },
          ),
          if (_baslangicSaati != null)
            TextButton(
              onPressed: () => setState(() {
                _baslangicSaati = null;
                _bitisSaati = null;
              }),
              child: const Text(
                "Saat Kuralını Temizle",
                style: TextStyle(color: Colors.red),
              ),
            ),
          const Divider(),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 10),
            child: Text(
              "Kişisel Bildirim Sesi",
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
          DropdownButtonFormField<String>(
            initialValue: _seciliSes,
            decoration: const InputDecoration(border: OutlineInputBorder()),
            items: ["Varsayılan Ses", "Zil Sesi 1", "Kuş Sesi", "Siren"]
                .map((String val) {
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
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text("Sadece Sistem Yöneticisi üye atabilir."),
                  ),
                );
                return;
              }
              if (widget.rol == "Yönetici") {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text("Sistem Yöneticisi aileden atılamaz!"),
                  ),
                );
                return;
              }
              await FirebaseDatabase.instance
                  .ref()
                  .child("Aileler/${widget.aileKodu}/Uyeler/${widget.uid}")
                  .remove();
              await FirebaseDatabase.instance
                  .ref()
                  .child("Kullanicilar/${widget.uid}")
                  .update({"aileKodu": null});
              if (!mounted) return;
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text("${widget.isim} aileden çıkarıldı.")),
              );
            },
            icon: const Icon(Icons.person_remove),
            label: const Text("AİLEDEN AT"),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
              minimumSize: const Size(double.infinity, 50),
            ),
          ),
        ],
      ),
    );
  }
}
