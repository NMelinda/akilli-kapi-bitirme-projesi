# Akıllı Kapı — Bitirme Projesi

IoT tabanlı akıllı kapı sistemi için Flutter ve Firebase ile geliştirilen mobil kontrol uygulaması. Beykent Üniversitesi Bilgisayar Programcılığı bitirme projesi (Haziran 2026).

**Teknolojiler:** Flutter (Dart), Firebase Authentication, Firebase Realtime Database, Firebase Cloud Messaging, Material 3

## Özellikler

- **Gerçek zamanlı kapı kontrolü:** Firebase Realtime Database üzerinden kapıyı uzaktan açma ve kilitleme
- **Aile ağı ve rol yönetimi:** 6 haneli davet koduyla aile oluşturma veya mevcut aileye katılma, yönetici/üye rolleri ve üye çıkarma
- **Giriş-çıkış geçmişi:** Kapıyı kimin, ne zaman açıp kilitlediğini gerçek zamanlı kaydetme ve listeleme
- **Deprem acil durum modu:** Deprem sinyali tetiklendiğinde kapıyı otomatik açık konuma alma
- **Kullanıcı hesabı ve tema:** E-posta/şifre ile kayıt ve giriş, profil düzenleme, açık/koyu/sistem tema desteği

## Ekran görüntüleri

<table>
<tr>
<td align="center" valign="top"><img src="ekran-goruntuleri/01-acilis.png" width="200" alt="Açılış"><br>Açılış</td>
<td align="center" valign="top"><img src="ekran-goruntuleri/02-giris.png" width="200" alt="Giriş"><br>Giriş</td>
<td align="center" valign="top"><img src="ekran-goruntuleri/03-kayit.png" width="200" alt="Kayıt"><br>Kayıt</td>
<td align="center" valign="top"><img src="ekran-goruntuleri/04-rol-secimi.png" width="200" alt="Rol seçimi"><br>Rol seçimi</td>
</tr>
<tr>
<td align="center" valign="top"><img src="ekran-goruntuleri/05-aile-kurulumu.png" width="200" alt="Aile kurulumu"><br>Aile kurulumu</td>
<td align="center" valign="top"><img src="ekran-goruntuleri/06-ana-ekran.png" width="200" alt="Ana ekran"><br>Ana ekran</td>
<td align="center" valign="top"><img src="ekran-goruntuleri/07-koyu-tema.png" width="200" alt="Koyu tema"><br>Koyu tema</td>
<td align="center" valign="top"><img src="ekran-goruntuleri/08-deprem-modu.png" width="200" alt="Deprem modu"><br>Deprem modu</td>
</tr>
<tr>
<td align="center" valign="top"><img src="ekran-goruntuleri/09-menu.png" width="200" alt="Menü"><br>Menü</td>
<td align="center" valign="top"><img src="ekran-goruntuleri/10-aile-uyeleri.png" width="200" alt="Aile üyeleri"><br>Aile üyeleri</td>
<td align="center" valign="top"><img src="ekran-goruntuleri/11-profil.png" width="200" alt="Profil"><br>Profil</td>
<td align="center" valign="top"><img src="ekran-goruntuleri/12-sistem-ayarlari.png" width="200" alt="Sistem ayarları"><br>Sistem ayarları</td>
</tr>
<tr>
<td align="center" valign="top"><img src="ekran-goruntuleri/13-aile-ayarlari.png" width="200" alt="Aile ayarları"><br>Aile ayarları</td>
<td align="center" valign="top"><img src="ekran-goruntuleri/14-hakkimizda.png" width="200" alt="Hakkımızda"><br>Hakkımızda</td>
<td align="center" valign="top"><img src="ekran-goruntuleri/15-davet-kodu.png" width="200" alt="Davet kodu"><br>Davet kodu</td>
</tr>
</table>

## Klasör yapısı

| Yol | İçerik |
|---|---|
| `lib/main.dart`, `lib/tema.dart` | Uygulama giriş noktası ve tema yönetimi |
| `lib/screens/splash_ekrani.dart` | Oturum ve aile yönlendirmesi |
| `lib/screens/giris_ekrani.dart` | E-posta/şifre ile giriş ve rol seçerek kayıt |
| `lib/screens/aile_secim_ekrani.dart` | Aile ağı oluşturma veya 6 haneli kodla katılma |
| `lib/screens/ana_ekran.dart` | Aileye özel kapı kontrolü, deprem modu ve geçmiş |
| `lib/screens/profil_sayfasi.dart` | Profil düzenleme |
| `lib/screens/sistem_ayarlari_sayfasi.dart` | Tema seçimi ve deprem simülasyonu |
| `lib/screens/aile_ayarlari_sayfasi.dart` | Üye listesi, rol güncelleme ve üye çıkarma |
| `lib/screens/hakkimizda_sayfasi.dart` | Uygulama bilgisi ve geri bildirim |

## Kurulum

Gereksinimler: Flutter SDK (Dart ^3.11.4), Android Studio veya Xcode ve bir Firebase projesi.

1. Depoyu indirin ve paketleri yükleyin:
   ```bash
   flutter pub get
   ```
2. Kendi Firebase projenizi bağlayın (Authentication — Email/Password ve Realtime Database etkin olmalıdır):
   ```bash
   flutterfire configure
   ```
   Alternatif olarak `lib/firebase_options.example.dart` ve `android/app/google-services.example.json` şablonlarını kopyalayıp kendi proje bilgilerinizle doldurabilirsiniz.
3. Uygulamayı çalıştırın:
   ```bash
   flutter run
   ```

> **Not:** Canlı Firebase anahtarları güvenlik nedeniyle depoya eklenmemiştir. Bu depo yalnızca mobil uygulama kodunu içerir.
