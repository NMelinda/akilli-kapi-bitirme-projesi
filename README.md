# Akıllı Kapı — Bitirme Projesi

IoT tabanlı akıllı kapı sistemi için Flutter ve Firebase ile geliştirilen mobil kontrol uygulaması. Beykent Üniversitesi Bilgisayar Programcılığı bitirme projesi (Haziran 2026).

**Teknolojiler:** Flutter (Dart), Firebase Authentication, Firebase Realtime Database, Firebase Cloud Messaging, Material 3

## Özellikler

- **Gerçek zamanlı kapı kontrolü:** Firebase Realtime Database üzerinden kapıyı uzaktan açma ve kilitleme
- **Aile ağı ve rol yönetimi:** 6 haneli davet koduyla aile oluşturma veya mevcut aileye katılma, yönetici/üye rolleri ve üye çıkarma
- **Giriş-çıkış geçmişi:** Kapıyı kimin, ne zaman açıp kilitlediğini gerçek zamanlı kaydetme ve listeleme
- **Deprem acil durum modu:** Deprem sinyali tetiklendiğinde kapıyı otomatik açık konuma alma
- **Kullanıcı hesabı ve tema:** E-posta/şifre ile kayıt ve giriş, profil düzenleme, açık/koyu/sistem tema desteği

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
