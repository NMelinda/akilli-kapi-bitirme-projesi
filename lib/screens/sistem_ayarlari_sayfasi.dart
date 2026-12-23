import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/material.dart';

import '../tema.dart';

class SistemAyarlariSayfasi extends StatelessWidget {
  final String aileKodu;

  const SistemAyarlariSayfasi({super.key, required this.aileKodu});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Sistem Ayarları")),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const Text(
            "TEMA SEÇİMİ",
            style: TextStyle(fontWeight: FontWeight.bold, color: Colors.grey),
          ),
          const SizedBox(height: 10),
          ValueListenableBuilder<ThemeMode>(
            valueListenable: temaNotifier,
            builder: (context, currentMode, child) {
              return SegmentedButton<ThemeMode>(
                segments: const [
                  ButtonSegment(
                    value: ThemeMode.light,
                    icon: Icon(Icons.light_mode),
                    label: Text("Aydınlık"),
                  ),
                  ButtonSegment(
                    value: ThemeMode.dark,
                    icon: Icon(Icons.dark_mode),
                    label: Text("Karanlık"),
                  ),
                  ButtonSegment(
                    value: ThemeMode.system,
                    icon: Icon(Icons.settings_suggest),
                    label: Text("Otomatik"),
                  ),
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
            },
          ),
          const SizedBox(height: 40),
          const Text(
            "ACİL DURUM TESTİ",
            style: TextStyle(fontWeight: FontWeight.bold, color: Colors.grey),
          ),
          const SizedBox(height: 10),
          Card(
            child: ListTile(
              leading: const Icon(Icons.warning, color: Colors.red),
              title: const Text("Deprem Simülasyonu"),
              subtitle: const Text("Aile cihazlarında deprem alarmını tetikler."),
              trailing: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.red,
                  foregroundColor: Colors.white,
                ),
                onPressed: aileKodu.isEmpty
                    ? null
                    : () {
                        FirebaseDatabase.instance
                            .ref()
                            .child("Aileler/$aileKodu/Deprem")
                            .set(true);
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text("Deprem simülasyonu tetiklendi!"),
                            backgroundColor: Colors.red,
                          ),
                        );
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
