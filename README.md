# Bitki Hastalık Tespit Projesi
Bu proje, derin öğrenme ve görüntü işleme teknikleri kullanılarak bitki yapraklarındaki hastalıkların tespit edilmesi amacıyla geliştirilmiştir. Mobil uygulama Flutter ile geliştirilmiş olup, TensorFlow Lite modeli kullanılarak cihaz üzerinde hastalık analizi yapılmaktadır.

## Proje Özellikleri
- Yaprak fotoğrafından hastalık tespiti
- TensorFlow Lite ile çevrimdışı analiz
- Kullanıcı kayıt ve giriş sistemi
- Analiz geçmişi görüntüleme
- Hastalık bilgileri ve bakım önerileri
- 15 günlük tedavi/bakım planı
- Yaprak olmayan görselleri tespit eden Non-Leaf sınıfı

## Kullanılan Teknolojiler
- Flutter
- Dart
- TensorFlow
- TensorFlow Lite
- Python
- Google Colab
- SQLite (sqflite)
- Image Picker

## Veri Seti
Model eğitimi için PlantVillage veri seti kullanılmıştır. Yaprak olmayan görsellerin yanlış sınıflandırılmasını önlemek amacıyla veri setine ayrıca Non-Leaf sınıfı eklenmiş ve model yeniden eğitilmiştir.

## Proje Amacı
Bitki hastalıklarının erken teşhis edilmesini sağlayarak üreticilere hızlı ve pratik bir karar destek sistemi sunmaktır.

Bitki hastalıklarının erken teşhis edilmesini sağlayarak üreticilere hızlı ve pratik bir karar destek sistemi sunmaktır.
