import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image/image.dart' as img;
import 'package:image_picker/image_picker.dart';
import 'package:tflite_flutter/tflite_flutter.dart';

import 'database_helper.dart';

int? aktifKullaniciId;

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await DatabaseHelper.instance.database;
  await DatabaseHelper.instance.varsayilanHastaliklariEkle();

  runApp(const BitkiApp());
}

class BitkiApp extends StatelessWidget {
  const BitkiApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Bitki Hastalık Analizi',
      theme: ThemeData(
        primarySwatch: Colors.green,
        scaffoldBackgroundColor: Colors.green.shade50,
      ),
      home: const GirisSayfasi(),
    );
  }
}

class GirisSayfasi extends StatelessWidget {
  const GirisSayfasi({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.green.shade50,
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(
                Icons.eco,
                size: 90,
                color: Colors.green,
              ),
              const SizedBox(height: 20),
              const Text(
                "Bitki Hastalık Analizi",
                style: TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.bold,
                  color: Colors.green,
                ),
              ),
              const SizedBox(height: 12),
              const Text(
                "Yaprak fotoğrafı yükleyerek hastalık tahmini yapın.",
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 40),
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const LoginSayfasi(),
                      ),
                    );
                  },
                  child: const Text("Giriş Yap"),
                ),
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                height: 50,
                child: OutlinedButton(
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const KayitSayfasi(),
                      ),
                    );
                  },
                  child: const Text("Üye Ol"),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class LoginSayfasi extends StatefulWidget {
  const LoginSayfasi({super.key});

  @override
  State<LoginSayfasi> createState() => _LoginSayfasiState();
}

class _LoginSayfasiState extends State<LoginSayfasi> {
  final TextEditingController emailController = TextEditingController();
  final TextEditingController sifreController = TextEditingController();

  bool yukleniyor = false;

  Future<void> girisYap() async {
    final email = emailController.text.trim();
    final sifre = sifreController.text.trim();

    if (email.isEmpty || sifre.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Lütfen e-posta ve şifre alanlarını doldurun"),
        ),
      );
      return;
    }

    setState(() {
      yukleniyor = true;
    });

    try {
      final kayitliKullanici =
      await DatabaseHelper.instance.kullaniciGetir(email);

      if (!mounted) return;

      if (kayitliKullanici == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("Bu e-posta ile kayıtlı kullanıcı bulunamadı"),
          ),
        );
        return;
      }

      final kullanici = await DatabaseHelper.instance.girisYap(email, sifre);

      if (!mounted) return;

      if (kullanici != null) {
        aktifKullaniciId = kullanici["id"];

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("Giriş başarılı"),
          ),
        );

        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (context) => const AnaSayfa(),
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("Şifre hatalı"),
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text("Giriş yapılırken hata oluştu: $e"),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          yukleniyor = false;
        });
      }
    }
  }

  @override
  void dispose() {
    emailController.dispose();
    sifreController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Giriş Yap"),
      ),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            const SizedBox(height: 40),
            TextField(
              controller: emailController,
              keyboardType: TextInputType.emailAddress,
              decoration: const InputDecoration(
                labelText: "E-posta",
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: sifreController,
              obscureText: true,
              decoration: const InputDecoration(
                labelText: "Şifre",
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                onPressed: yukleniyor ? null : girisYap,
                child: yukleniyor
                    ? const SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                )
                    : const Text("Giriş Yap"),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class KayitSayfasi extends StatefulWidget {
  const KayitSayfasi({super.key});

  @override
  State<KayitSayfasi> createState() => _KayitSayfasiState();
}

class _KayitSayfasiState extends State<KayitSayfasi> {
  final TextEditingController adSoyadController = TextEditingController();
  final TextEditingController emailController = TextEditingController();
  final TextEditingController sifreController = TextEditingController();

  bool yukleniyor = false;

  Future<void> kayitOl() async {
    final adSoyad = adSoyadController.text.trim();
    final email = emailController.text.trim();
    final sifre = sifreController.text.trim();

    if (adSoyad.isEmpty || email.isEmpty || sifre.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Lütfen tüm alanları doldurun"),
        ),
      );
      return;
    }

    if (sifre.length < 6) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Şifre en az 6 karakter olmalı"),
        ),
      );
      return;
    }

    setState(() {
      yukleniyor = true;
    });

    try {
      await DatabaseHelper.instance.kullaniciKaydet(adSoyad, email, sifre);

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Kayıt başarılı"),
        ),
      );

      Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Bu e-posta zaten kayıtlı olabilir"),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          yukleniyor = false;
        });
      }
    }
  }

  @override
  void dispose() {
    adSoyadController.dispose();
    emailController.dispose();
    sifreController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Üye Ol"),
      ),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            const SizedBox(height: 40),
            TextField(
              controller: adSoyadController,
              decoration: const InputDecoration(
                labelText: "Ad Soyad",
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: emailController,
              keyboardType: TextInputType.emailAddress,
              decoration: const InputDecoration(
                labelText: "E-posta",
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: sifreController,
              obscureText: true,
              decoration: const InputDecoration(
                labelText: "Şifre",
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                onPressed: yukleniyor ? null : kayitOl,
                child: yukleniyor
                    ? const SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                )
                    : const Text("Kayıt Ol"),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class AnaSayfa extends StatefulWidget {
  const AnaSayfa({super.key});

  @override
  State<AnaSayfa> createState() => _AnaSayfaState();
}

class _AnaSayfaState extends State<AnaSayfa> {
  File? secilenResim;
  String sonuc = "Henüz analiz yapılmadı.";
  bool modelYukleniyor = true;

  Interpreter? interpreter;
  List<String> labels = [];

  Map<String, dynamic>? sonHastalikBilgisi;
  String? sonHastalikLabel;
  String? sonTurkceHastalikAdi;

  final Map<String, String> turkceEtiketler = {
    "Apple___Apple_scab": "Elma Kara Leke",
    "Apple___Black_rot": "Elma Siyah Çürüklük",
    "Apple___Cedar_apple_rust": "Elma Sedir Pası",
    "Apple___healthy": "Sağlıklı Elma",
    "Blueberry___healthy": "Sağlıklı Yaban Mersini",
    "Cherry_(including_sour)___Powdery_mildew": "Kiraz Külleme Hastalığı",
    "Cherry_(including_sour)___healthy": "Sağlıklı Kiraz",
    "Corn_(maize)___Cercospora_leaf_spot Gray_leaf_spot":
    "Mısır Yaprak Lekesi",
    "Corn_(maize)___Common_rust_": "Mısır Pas Hastalığı",
    "Corn_(maize)___Northern_Leaf_Blight": "Mısır Kuzey Yaprak Yanıklığı",
    "Corn_(maize)___healthy": "Sağlıklı Mısır",
    "Grape___Black_rot": "Üzüm Siyah Çürüklük",
    "Grape___Esca_(Black_Measles)": "Üzüm Esca Hastalığı",
    "Grape___Leaf_blight_(Isariopsis_Leaf_Spot)": "Üzüm Yaprak Yanıklığı",
    "Grape___healthy": "Sağlıklı Üzüm",
    "Non_Leaf": "Yaprak Değil",
    "not_leaf": "Yaprak Değil",
    "Orange___Haunglongbing_(Citrus_greening)":
    "Portakal Yeşillenme Hastalığı",
    "Peach___Bacterial_spot": "Şeftali Bakteriyel Leke",
    "Peach___healthy": "Sağlıklı Şeftali",
    "Pepper,_bell___Bacterial_spot": "Biber Bakteriyel Leke",
    "Pepper,_bell___healthy": "Sağlıklı Biber",
    "Potato___Early_blight": "Patates Erken Yanıklık",
    "Potato___Late_blight": "Patates Geç Yanıklık",
    "Potato___healthy": "Sağlıklı Patates",
    "Raspberry___healthy": "Sağlıklı Ahududu",
    "Soybean___healthy": "Sağlıklı Soya",
    "Squash___Powdery_mildew": "Kabak Külleme Hastalığı",
    "Strawberry___Leaf_scorch": "Çilek Yaprak Yanıklığı",
    "Strawberry___healthy": "Sağlıklı Çilek",
    "Tomato___Bacterial_spot": "Domates Bakteriyel Leke",
    "Tomato___Early_blight": "Domates Erken Yanıklık",
    "Tomato___Late_blight": "Domates Geç Yanıklık",
    "Tomato___Leaf_Mold": "Domates Yaprak Küfü",
    "Tomato___Septoria_leaf_spot": "Domates Septoria Yaprak Lekesi",
    "Tomato___Spider_mites Two-spotted_spider_mite":
    "Domates Kırmızı Örümcek Akarı",
    "Tomato___Target_Spot": "Domates Hedef Lekesi",
    "Tomato___Tomato_Yellow_Leaf_Curl_Virus":
    "Domates Sarı Yaprak Kıvırcıklık Virüsü",
    "Tomato___Tomato_mosaic_virus": "Domates Mozaik Virüsü",
    "Tomato___healthy": "Sağlıklı Domates",
  };

  @override
  void initState() {
    super.initState();
    modeliYukle();
  }

  Future<void> modeliYukle() async {
    try {
      interpreter = await Interpreter.fromAsset("assets/bitki_model.tflite");

      if (!mounted) return;

      final labelData =
      await DefaultAssetBundle.of(context).loadString("assets/labels.txt");

      if (!mounted) return;

      labels = labelData
          .split('\n')
          .map((e) => e.trim())
          .where((e) => e.isNotEmpty)
          .toList();

      setState(() {
        modelYukleniyor = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        modelYukleniyor = false;
        sonuc = "Model yüklenemedi: $e";
      });
    }
  }

  Future<void> galeridenResimSec() async {
    await resimAl(ImageSource.gallery);
  }

  Future<void> kameradanResimCek() async {
    await resimAl(ImageSource.camera);
  }

  Future<void> resimAl(ImageSource kaynak) async {
    final picker = ImagePicker();

    final XFile? image = await picker.pickImage(
      source: kaynak,
      imageQuality: 90,
    );

    if (!mounted) return;
    if (image == null) return;

    final dosya = File(image.path);

    setState(() {
      secilenResim = dosya;
      sonuc = "Analiz yapılıyor...";
      sonHastalikBilgisi = null;
      sonHastalikLabel = null;
      sonTurkceHastalikAdi = null;
    });

    await tahminYap(dosya);
  }

  Future<void> tahminYap(File imageFile) async {
    if (interpreter == null || labels.isEmpty) {
      if (!mounted) return;

      setState(() {
        sonuc = "Model veya labels dosyası yüklenemedi.";
      });
      return;
    }

    final bytes = await imageFile.readAsBytes();

    if (!mounted) return;

    final img.Image? image = img.decodeImage(bytes);

    if (image == null) {
      setState(() {
        sonuc = "Resim okunamadı.";
      });
      return;
    }

    final img.Image resizedImage = img.copyResize(
      image,
      width: 224,
      height: 224,
    );

    final input = List.generate(
      1,
          (_) => List.generate(
        224,
            (y) => List.generate(
          224,
              (x) {
            final pixel = resizedImage.getPixel(x, y);
            return [
              pixel.r / 255.0,
              pixel.g / 255.0,
              pixel.b / 255.0,
            ];
          },
        ),
      ),
    );

    final output = List.generate(
      1,
          (_) => List.filled(labels.length, 0.0),
    );

    interpreter!.run(input, output);

    int maxIndex = 0;
    double maxValue = output[0][0];

    for (int i = 1; i < output[0].length; i++) {
      if (output[0][i] > maxValue) {
        maxValue = output[0][i];
        maxIndex = i;
      }
    }

    final String ingilizceSonuc = labels[maxIndex];
    final String turkceSonuc =
        turkceEtiketler[ingilizceSonuc] ?? ingilizceSonuc;

    final double guven = maxValue * 100;

    if (guven < 60) {
      if (!mounted) return;

      setState(() {
        sonuc =
        "Model bu görüntüden emin olamadı.\n\nLütfen daha net ve yakından çekilmiş bir yaprak fotoğrafı yükleyin.\n\nGüven oranı: ${guven.toStringAsFixed(2)}%";
        sonHastalikBilgisi = null;
        sonHastalikLabel = null;
        sonTurkceHastalikAdi = null;
      });

      return;
    }

    final hastalikBilgisi =
    await DatabaseHelper.instance.hastalikGetir(ingilizceSonuc);

    if (!mounted) return;

    String sonucMetni =
        "Tahmin: $turkceSonuc\n($ingilizceSonuc)\nGüven oranı: ${guven.toStringAsFixed(2)}%";

    sonHastalikBilgisi = hastalikBilgisi;
    sonHastalikLabel = ingilizceSonuc;
    sonTurkceHastalikAdi = turkceSonuc;

    if (hastalikBilgisi == null) {
      sonucMetni += "\n\nBu sonuç için veritabanında kayıt bulunamadı.";
      sonHastalikBilgisi = null;
      sonHastalikLabel = null;
      sonTurkceHastalikAdi = null;
    } else if (ingilizceSonuc == "Non_Leaf" || ingilizceSonuc == "not_leaf") {
      sonucMetni += """

Bu görsel yaprak olarak algılanmadı.

Açıklama:
${hastalikBilgisi["belirtiler"] ?? "-"}

Öneri:
${hastalikBilgisi["bakim_onerileri"] ?? "-"}

Uyarı:
${hastalikBilgisi["uyarilar"] ?? "-"}
""";

      sonHastalikBilgisi = null;
      sonHastalikLabel = null;
      sonTurkceHastalikAdi = null;
    } else if (ingilizceSonuc.toLowerCase().contains("healthy")) {
      sonucMetni += """

Bitki sağlıklı görünüyor. Tedavi gerekmez.

Hastalık Türü:
${hastalikBilgisi["hastalik_turu"] ?? "-"}

Risk:
${hastalikBilgisi["risk"] ?? "-"}

Bakım Önerileri:
${hastalikBilgisi["bakim_onerileri"] ?? "-"}

Uyarılar:
${hastalikBilgisi["uyarilar"] ?? "-"}

15 günlük bakım planını görmek için aşağıdaki butona bas.
""";
    } else {
      sonucMetni += """

Hastalık Türü:
${hastalikBilgisi["hastalik_turu"] ?? "-"}

Risk:
${hastalikBilgisi["risk"] ?? "-"}

Belirtiler:
${hastalikBilgisi["belirtiler"] ?? "-"}

Bakım Önerileri:
${hastalikBilgisi["bakim_onerileri"] ?? "-"}

Uyarılar:
${hastalikBilgisi["uyarilar"] ?? "-"}

Tedavi planını görmek için aşağıdaki butona bas.
""";
    }

    setState(() {
      sonuc = sonucMetni;
    });

    if (aktifKullaniciId != null) {
      await DatabaseHelper.instance.analizKaydet(
        userId: aktifKullaniciId!,
        resimYolu: imageFile.path,
        tahminSonucu: sonucMetni,
      );
    }
  }

  Widget _tedaviButonu() {
    if (sonHastalikBilgisi == null ||
        sonHastalikLabel == null ||
        sonTurkceHastalikAdi == null) {
      return const SizedBox.shrink();
    }

    final String plan = sonHastalikBilgisi!["tedavi_plani"] ?? "";

    if (plan.trim().isEmpty) {
      return const SizedBox.shrink();
    }

    final bool saglikli = sonHastalikLabel!.toLowerCase().contains("healthy");

    return Padding(
      padding: const EdgeInsets.only(top: 16),
      child: SizedBox(
        width: double.infinity,
        height: 54,
        child: ElevatedButton.icon(
          icon: Icon(saglikli ? Icons.eco : Icons.checklist),
          label: Text(
            saglikli
                ? "15 Günlük Bakım Planını Aç"
                : "15 Günlük Tedavi Planını Aç",
          ),
          onPressed: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => TedaviPlanSayfasi(
                  label: sonHastalikLabel!,
                  hastalikAdi: sonTurkceHastalikAdi!,
                  tedaviPlani: plan,
                  saglikliMi: saglikli,
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  @override
  void dispose() {
    interpreter?.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.green.shade50,
      appBar: AppBar(
        title: const Text("Bitki Analizi"),
        automaticallyImplyLeading: false,
        actions: [
          IconButton(
            icon: const Icon(Icons.history),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const GecmisSayfasi(),
                ),
              );
            },
          ),
          IconButton(
            onPressed: () {
              aktifKullaniciId = null;

              Navigator.pushReplacement(
                context,
                MaterialPageRoute(
                  builder: (context) => const GirisSayfasi(),
                ),
              );
            },
            icon: const Icon(Icons.logout),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            if (modelYukleniyor) const LinearProgressIndicator(),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: Colors.green.shade100,
                borderRadius: BorderRadius.circular(18),
              ),
              child: const Text(
                "Yaprak fotoğrafı seç, hastalığı öğren ve tedavi planını takip et.",
                style: TextStyle(fontSize: 16),
              ),
            ),
            const SizedBox(height: 20),
            Container(
              width: double.infinity,
              height: 240,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: Colors.green),
              ),
              child: secilenResim == null
                  ? const Center(child: Text("Henüz fotoğraf seçilmedi"))
                  : ClipRRect(
                borderRadius: BorderRadius.circular(20),
                child: Image.file(
                  secilenResim!,
                  fit: BoxFit.cover,
                ),
              ),
            ),
            const SizedBox(height: 20),
            ElevatedButton.icon(
              onPressed: modelYukleniyor ? null : kameradanResimCek,
              icon: const Icon(Icons.camera_alt),
              label: const Text("Kameradan Fotoğraf Çek"),
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: modelYukleniyor ? null : galeridenResimSec,
              icon: const Icon(Icons.image),
              label: const Text("Galeriden Fotoğraf Seç"),
            ),
            const SizedBox(height: 24),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: Colors.green.shade200),
              ),
              child: Text(
                sonuc,
                style: const TextStyle(
                  fontSize: 16,
                  height: 1.35,
                ),
              ),
            ),
            _tedaviButonu(),
          ],
        ),
      ),
    );
  }
}

class TedaviPlanSayfasi extends StatefulWidget {
  final String label;
  final String hastalikAdi;
  final String tedaviPlani;
  final bool saglikliMi;

  const TedaviPlanSayfasi({
    super.key,
    required this.label,
    required this.hastalikAdi,
    required this.tedaviPlani,
    required this.saglikliMi,
  });

  @override
  State<TedaviPlanSayfasi> createState() => _TedaviPlanSayfasiState();
}

class _TedaviPlanSayfasiState extends State<TedaviPlanSayfasi> {
  Map<int, bool> tamamlananGunler = {};
  bool yukleniyor = true;

  List<String> get gunler {
    return widget.tedaviPlani
        .split('\n')
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();
  }

  @override
  void initState() {
    super.initState();
    durumlariYukle();
  }

  Future<void> durumlariYukle() async {
    if (aktifKullaniciId == null) {
      setState(() {
        yukleniyor = false;
      });
      return;
    }

    final durumlar = await DatabaseHelper.instance.tedaviDurumGetir(
      userId: aktifKullaniciId!,
      label: widget.label,
    );

    if (!mounted) return;

    setState(() {
      tamamlananGunler = durumlar;
      yukleniyor = false;
    });
  }

  Future<void> gunDurumuDegistir(int gunNo, bool deger) async {
    if (deger == true && gunNo > 1) {
      final oncekiGunTamamlandi = tamamlananGunler[gunNo - 1] ?? false;

      if (!oncekiGunTamamlandi) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              "$gunNo. günü işaretlemek için önce ${gunNo - 1}. günü tamamlamalısın.",
            ),
          ),
        );
        return;
      }
    }

    setState(() {
      tamamlananGunler[gunNo] = deger;
    });

    if (aktifKullaniciId != null) {
      await DatabaseHelper.instance.tedaviDurumGuncelle(
        userId: aktifKullaniciId!,
        label: widget.label,
        gunNo: gunNo,
        tamamlandi: deger,
      );
    }

    if (!mounted) return;

    final toplamGun = gunler.length;
    final tamamlananSayisi =
        tamamlananGunler.values.where((e) => e == true).length;

    if (tamamlananSayisi == toplamGun && toplamGun > 0) {
      showDialog(
        context: context,
        builder: (dialogContext) {
          return AlertDialog(
            title: Text(
              widget.saglikliMi
                  ? "Bakım Süreci Tamamlandı"
                  : "Tedavi Süreci Tamamlandı",
            ),
            content: Text(
              widget.saglikliMi
                  ? "15 günlük bakım planı tamamlandı. Bitki sağlıklı görünüyorsa normal bakım düzenine devam edebilirsiniz."
                  : "15 günlük tedavi planı tamamlandı. Bitkide iyileşme varsa bakım önerilerine devam edin. İyileşme yoksa bir ziraat uzmanına danışmanız önerilir.",
            ),
            actions: [
              TextButton(
                onPressed: () {
                  Navigator.pop(dialogContext);
                },
                child: const Text("Tamam"),
              ),
            ],
          );
        },
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final toplamGun = gunler.length;
    final tamamlananSayisi =
        tamamlananGunler.values.where((e) => e == true).length;
    final oran = toplamGun == 0 ? 0.0 : tamamlananSayisi / toplamGun;

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.saglikliMi ? "Bakım Planı" : "Tedavi Planı"),
      ),
      backgroundColor: Colors.green.shade50,
      body: yukleniyor
          ? const Center(child: CircularProgressIndicator())
          : ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.green,
              borderRadius: BorderRadius.circular(22),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.hastalikAdi,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 23,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  "$tamamlananSayisi / $toplamGun gün tamamlandı",
                  style: const TextStyle(color: Colors.white),
                ),
                const SizedBox(height: 14),
                LinearProgressIndicator(value: oran),
              ],
            ),
          ),
          const SizedBox(height: 20),
          ...List.generate(gunler.length, (index) {
            final gunNo = index + 1;
            final tamamlandi = tamamlananGunler[gunNo] ?? false;

            final oncekiGunTamamlandi =
            gunNo == 1 ? true : (tamamlananGunler[gunNo - 1] ?? false);

            final tikAtilabilir = tamamlandi || oncekiGunTamamlandi;

            return Card(
              margin: const EdgeInsets.only(bottom: 12),
              color: tikAtilabilir ? Colors.white : Colors.grey.shade200,
              child: CheckboxListTile(
                value: tamamlandi,
                activeColor: Colors.green,
                onChanged: tikAtilabilir
                    ? (value) {
                  gunDurumuDegistir(gunNo, value ?? false);
                }
                    : null,
                title: Text("$gunNo. Gün"),
                subtitle: Text(
                  tikAtilabilir
                      ? gunler[index]
                      .replaceFirst("$gunNo. Gün:", "")
                      .trim()
                      : "Önce önceki günü tamamlamalısın.",
                ),
              ),
            );
          }),
        ],
      ),
    );
  }
}

class GecmisSayfasi extends StatefulWidget {
  const GecmisSayfasi({super.key});

  @override
  State<GecmisSayfasi> createState() => _GecmisSayfasiState();
}

class _GecmisSayfasiState extends State<GecmisSayfasi> {
  List<Map<String, dynamic>> gecmis = [];
  bool yukleniyor = true;

  @override
  void initState() {
    super.initState();
    gecmisiYukle();
  }

  Future<void> gecmisiYukle() async {
    if (aktifKullaniciId == null) {
      setState(() {
        yukleniyor = false;
      });
      return;
    }

    final sonuc =
    await DatabaseHelper.instance.analizGecmisiGetir(aktifKullaniciId!);

    if (!mounted) return;

    setState(() {
      gecmis = sonuc;
      yukleniyor = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.green.shade50,
      appBar: AppBar(
        title: const Text("Analiz Geçmişi"),
      ),
      body: yukleniyor
          ? const Center(child: CircularProgressIndicator())
          : gecmis.isEmpty
          ? const Center(child: Text("Henüz analiz geçmişi yok."))
          : ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: gecmis.length,
        itemBuilder: (context, index) {
          final item = gecmis[index];
          final resimYolu = item["resim_yolu"] ?? "";
          final tahmin = item["tahmin_sonucu"] ?? "";
          final tarih = item["tarih"] ?? "";

          return Card(
            margin: const EdgeInsets.only(bottom: 14),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(14),
                    child: File(resimYolu).existsSync()
                        ? Image.file(
                      File(resimYolu),
                      width: 90,
                      height: 90,
                      fit: BoxFit.cover,
                    )
                        : Container(
                      width: 90,
                      height: 90,
                      color: Colors.green.shade100,
                      child: const Icon(
                        Icons.image_not_supported,
                        color: Colors.green,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          tahmin.toString().split("\n").first,
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          tarih.toString(),
                          style: TextStyle(
                            color: Colors.grey.shade700,
                            fontSize: 12,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          tahmin.toString(),
                          maxLines: 4,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}