# VELORA – Mini Katalog Uygulaması

VELORA, Flutter kullanılarak geliştirilmiş modern tasarımlı bir cilt bakım ürünleri katalog uygulamasıdır. Kullanıcılar ürünleri inceleyebilir, arama ve kategori filtreleme işlemleri yapabilir, favorilerine ekleyebilir ve alışveriş sepetlerini yönetebilir.

## ✨ Özellikler

- **Ürün Kataloğu:** 30 farklı cilt bakım ürününü listeleme.
- **Ürün Detayları:** Ürün görsellerini, açıklamalarını, kategorilerini ve fiyatlarını görüntüleme.
- **Arama:** Ürün adına göre arama yapabilme.
- **Filtreleme ve Sıralama:** Kategorilere göre filtreleme ve ürünleri sıralama.
- **Favoriler:** Beğenilen ürünleri favorilere ekleme ve kaldırma.
- **Alışveriş Sepeti:** Ürün ekleme, çıkarma ve adet güncelleme.
- **Sepet Hesaplama:** Ürün adetlerine göre toplam tutarı hesaplama.
- **Kullanıcı Profili:** Profil bilgilerini görüntüleme ve düzenleme.
- **Veri Saklama:** Kullanıcı tercihlerini ve uygulama verilerini yerel olarak saklama.
- **Modern Arayüz:** Minimal, sade ve kullanıcı dostu tasarım.

## 🛠️ Kullanılan Teknolojiler

- Flutter 3.50.1 (Stable)
- Dart 3.14.0
- DevTools 2.61.0
- Material Design
- JSON
- SharedPreferences
- Image Picker
- Android Studio
- Visual Studio Code

## 📁 Proje Yapısı

```text
mini_katalog/
│
├── assets/
│   ├── data/
│   │   └── products.json
│   └── images/
│
├── lib/
│   ├── data/
│   │   └── products.dart
│   ├── models/
│   │   └── product.dart
│   └── main.dart
│
├── android/
├── ios/
├── web/
├── windows/
├── linux/
├── macos/
│
├── pubspec.yaml
└── README.md
```

## 🚀 Kurulum

Projeyi bilgisayarınıza indirin:

```bash
git clone https://github.com/ElifGoregen/VELORA-Mini-Katalog.git
```

Proje klasörüne girin:

```bash
cd VELORA-Mini-Katalog
```

Bağımlılıkları yükleyin:

```bash
flutter pub get
```

Uygulamayı çalıştırın:

```bash
flutter run
```

## 📱 APK

Android sürümünü çalıştırmak için release APK dosyası oluşturulabilir:

```bash
flutter build apk --release
```

Oluşturulan APK dosyası:

`build/app/outputs/flutter-apk/app-release.apk`

## 🖼️ Ekran Görüntüleri

Uygulamaya ait ekran görüntüleri aşağıdaki bölümde paylaşılacaktır.

<!-- Ekran görüntüleri screenshots klasörüne eklendikten sonra buraya yerleştirilecek. -->

## 👩‍💻 Geliştirici

**Elif Goregen**

Bilgisayar Mühendisliği

GitHub: [ElifGoregen](https://github.com/ElifGoregen)

---
## Ekran Görüntüleri

### Ana Sayfa
![Ana Sayfa](ss/ana-sayfa.jpeg)

### Ürün Detayı
![Ürün Detayı](ss/ürün-içeriği.jpeg)

### Favoriler
![Favoriler](ss/favoriler.jpeg)

### Kategoriler
![Kategoriler](ss/kategoriler.jpeg)

### Filtreleme
![Filtre](ss/filtre.jpeg)

### Sepet
![Sepet](ss/sepetim.jpeg)

### Profil
![Profil](ss/profil.jpeg)


## 🎬 Demo Videosu

VELORA mobil uygulamasının çalışma videosunu aşağıdaki bağlantıdan izleyebilir veya indirebilirsiniz.

[▶ VELORA Uygulama Demo Videosu](demo/velora.mp4)

Bu proje, Flutter ve Dart ile mobil uygulama geliştirme becerilerini uygulamalı olarak geliştirmek amacıyla hazırlanmıştır.
