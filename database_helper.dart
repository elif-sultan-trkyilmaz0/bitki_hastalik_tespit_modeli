import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._init();
  static Database? _database;

  DatabaseHelper._init();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB("bitki_app.db");
    return _database!;
  }

  Future<Database> _initDB(String fileName) async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, fileName);

    return await openDatabase(
      path,
      version: 5,
      onCreate: _createDB,
      onUpgrade: _upgradeDB,
    );
  }

  Future<void> _createDB(Database db, int version) async {
    await _createAllTables(db);
  }

  Future<void> _upgradeDB(Database db, int oldVersion, int newVersion) async {
    await _createAllTables(db);
  }

  Future<void> _createAllTables(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS kullanicilar (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        ad_soyad TEXT NOT NULL,
        email TEXT NOT NULL UNIQUE,
        sifre TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS hastaliklar (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        model_etiketi TEXT NOT NULL UNIQUE,
        turkce_ad TEXT NOT NULL,
        hastalik_turu TEXT,
        risk TEXT,
        belirtiler TEXT,
        tedavi_plani TEXT,
        bakim_onerileri TEXT,
        uyarilar TEXT
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS analiz_gecmisi (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        user_id INTEGER,
        resim_yolu TEXT,
        tahmin_sonucu TEXT,
        tarih TEXT
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS tedavi_ilerleme_durumu (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        user_id INTEGER,
        model_etiketi TEXT,
        gun_no INTEGER,
        tamamlandi INTEGER DEFAULT 0,
        UNIQUE(user_id, model_etiketi, gun_no)
      )
    ''');
  }

  Future<int> kullaniciKaydet(String adSoyad, String email, String sifre) async {
    final db = await instance.database;

    return await db.insert(
      "kullanicilar",
      {
        "ad_soyad": adSoyad,
        "email": email,
        "sifre": sifre,
      },
      conflictAlgorithm: ConflictAlgorithm.abort,
    );
  }

  Future<Map<String, dynamic>?> kullaniciGetir(String email) async {
    final db = await instance.database;

    final sonuc = await db.query(
      "kullanicilar",
      where: "email = ?",
      whereArgs: [email],
    );

    if (sonuc.isNotEmpty) return sonuc.first;
    return null;
  }

  Future<Map<String, dynamic>?> girisYap(String email, String sifre) async {
    final db = await instance.database;

    final sonuc = await db.query(
      "kullanicilar",
      where: "email = ? AND sifre = ?",
      whereArgs: [email, sifre],
    );

    if (sonuc.isNotEmpty) return sonuc.first;
    return null;
  }

  Future<void> analizKaydet({
    required int userId,
    required String resimYolu,
    required String tahminSonucu,
  }) async {
    final db = await instance.database;

    await db.insert(
      "analiz_gecmisi",
      {
        "user_id": userId,
        "resim_yolu": resimYolu,
        "tahmin_sonucu": tahminSonucu,
        "tarih": DateTime.now().toString(),
      },
    );
  }

  Future<List<Map<String, dynamic>>> analizGecmisiGetir(int userId) async {
    final db = await instance.database;

    return await db.query(
      "analiz_gecmisi",
      where: "user_id = ?",
      whereArgs: [userId],
      orderBy: "id DESC",
    );
  }

  Future<void> hastalikEkle({
    required String label,
    required String turkceAd,
    required String hastalikTuru,
    required String risk,
    required String belirtiler,
    required String tedaviPlani,
    required String bakimOnerileri,
    required String uyarilar,
  }) async {
    final db = await instance.database;

    await db.insert(
      "hastaliklar",
      {
        "model_etiketi": label,
        "turkce_ad": turkceAd,
        "hastalik_turu": hastalikTuru,
        "risk": risk,
        "belirtiler": belirtiler,
        "tedavi_plani": tedaviPlani,
        "bakim_onerileri": bakimOnerileri,
        "uyarilar": uyarilar,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<Map<String, dynamic>?> hastalikGetir(String label) async {
    final db = await instance.database;

    final sonuc = await db.query(
      "hastaliklar",
      where: "model_etiketi = ?",
      whereArgs: [label],
    );

    if (sonuc.isNotEmpty) return sonuc.first;
    return null;
  }

  Future<Map<int, bool>> tedaviDurumGetir({
    required int userId,
    required String label,
  }) async {
    final db = await instance.database;

    final sonuc = await db.query(
      "tedavi_ilerleme_durumu",
      where: "user_id = ? AND model_etiketi = ?",
      whereArgs: [userId, label],
    );

    final Map<int, bool> durumlar = {};

    for (final satir in sonuc) {
      durumlar[satir["gun_no"] as int] = satir["tamamlandi"] == 1;
    }

    return durumlar;
  }

  Future<void> tedaviDurumGuncelle({
    required int userId,
    required String label,
    required int gunNo,
    required bool tamamlandi,
  }) async {
    final db = await instance.database;

    await db.insert(
      "tedavi_ilerleme_durumu",
      {
        "user_id": userId,
        "model_etiketi": label,
        "gun_no": gunNo,
        "tamamlandi": tamamlandi ? 1 : 0,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> varsayilanHastaliklariEkle() async {
    final List<Map<String, String>> hastaliklar = [
      {
        "label": "Apple___Apple_scab",
        "turkceAd": "Elma Kara Leke",
        "hastalikTuru": "Mantar hastalığı",
        "risk": "Orta",
        "belirtiler": "Yapraklarda zeytin yeşili veya siyah lekeler görülür.",
        "bakimOnerileri": "Dökülen yaprakları temizle, ağacı havadar tut.",
        "uyarilar": "Kimyasal ilaç kullanırken etiket talimatına uy."
      },
      {
        "label": "Apple___Black_rot",
        "turkceAd": "Elma Siyah Çürüklük",
        "hastalikTuru": "Mantar hastalığı",
        "risk": "Yüksek",
        "belirtiler": "Yapraklarda kahverengi lekeler, meyvede siyah çürüme görülebilir.",
        "bakimOnerileri": "Hastalıklı yaprak, dal ve meyveleri uzaklaştır.",
        "uyarilar": "Yayılırsa meyve kaybına neden olabilir."
      },
      {
        "label": "Apple___Cedar_apple_rust",
        "turkceAd": "Elma Sedir Pası",
        "hastalikTuru": "Mantar hastalığı",
        "risk": "Orta",
        "belirtiler": "Yapraklarda turuncu-sarı pas lekeleri görülür.",
        "bakimOnerileri": "Ağacı havadar tut, enfekte yaprakları temizle.",
        "uyarilar": "Nemli havalarda daha hızlı yayılabilir."
      },
      {
        "label": "Apple___healthy",
        "turkceAd": "Sağlıklı Elma",
        "hastalikTuru": "Sağlıklı bitki",
        "risk": "Düşük",
        "belirtiler": "Hastalık belirtisi görülmemektedir.",
        "bakimOnerileri": "Düzenli sulama, budama ve yaprak kontrolü yap.",
        "uyarilar": "Belirti oluşursa tekrar analiz yap."
      },
      {
        "label": "Blueberry___healthy",
        "turkceAd": "Sağlıklı Yaban Mersini",
        "hastalikTuru": "Sağlıklı bitki",
        "risk": "Düşük",
        "belirtiler": "Hastalık belirtisi görülmemektedir.",
        "bakimOnerileri": "Toprak nemini dengede tut, yaprakları düzenli kontrol et.",
        "uyarilar": "Ani sararma veya leke görülürse tekrar analiz yap."
      },
      {
        "label": "Cherry_(including_sour)___Powdery_mildew",
        "turkceAd": "Kiraz Külleme Hastalığı",
        "hastalikTuru": "Mantar hastalığı",
        "risk": "Orta-Yüksek",
        "belirtiler": "Yapraklarda beyaz unumsu tabaka görülür.",
        "bakimOnerileri": "Ağacı havadar tut, fazla nemden kaçın.",
        "uyarilar": "Yayılırsa yaprak gelişimini zayıflatabilir."
      },
      {
        "label": "Cherry_(including_sour)___healthy",
        "turkceAd": "Sağlıklı Kiraz",
        "hastalikTuru": "Sağlıklı bitki",
        "risk": "Düşük",
        "belirtiler": "Hastalık belirtisi görülmemektedir.",
        "bakimOnerileri": "Düzenli budama ve yaprak kontrolü yap.",
        "uyarilar": "Lekelenme veya kuruma başlarsa tekrar analiz yap."
      },
      {
        "label": "Corn_(maize)___Cercospora_leaf_spot Gray_leaf_spot",
        "turkceAd": "Mısır Yaprak Lekesi",
        "hastalikTuru": "Mantar hastalığı",
        "risk": "Orta-Yüksek",
        "belirtiler": "Yapraklarda gri-kahverengi uzun lekeler görülür.",
        "bakimOnerileri": "Tarlada hava dolaşımını artır, hastalıklı kalıntıları temizle.",
        "uyarilar": "Yoğun yayılımda fotosentez azalabilir."
      },
      {
        "label": "Corn_(maize)___Common_rust_",
        "turkceAd": "Mısır Pas Hastalığı",
        "hastalikTuru": "Mantar hastalığı",
        "risk": "Orta",
        "belirtiler": "Yapraklarda pas rengi kabarcıklar oluşur.",
        "bakimOnerileri": "Yaprakları kontrol et, sık ekimden kaçın.",
        "uyarilar": "Nemli ortamda yayılım hızlanabilir."
      },
      {
        "label": "Corn_(maize)___Northern_Leaf_Blight",
        "turkceAd": "Mısır Kuzey Yaprak Yanıklığı",
        "hastalikTuru": "Mantar hastalığı",
        "risk": "Yüksek",
        "belirtiler": "Yapraklarda uzun, gri-yeşil yanıklık lekeleri görülür.",
        "bakimOnerileri": "Bitki artıklarını temizle, dayanıklı çeşit tercih et.",
        "uyarilar": "Şiddetli durumda verim kaybı oluşabilir."
      },
      {
        "label": "Corn_(maize)___healthy",
        "turkceAd": "Sağlıklı Mısır",
        "hastalikTuru": "Sağlıklı bitki",
        "risk": "Düşük",
        "belirtiler": "Hastalık belirtisi görülmemektedir.",
        "bakimOnerileri": "Düzenli sulama ve yaprak kontrolü yap.",
        "uyarilar": "Leke veya yanıklık görülürse tekrar analiz yap."
      },
      {
        "label": "Grape___Black_rot",
        "turkceAd": "Üzüm Siyah Çürüklük",
        "hastalikTuru": "Mantar hastalığı",
        "risk": "Yüksek",
        "belirtiler": "Yapraklarda kahverengi lekeler, meyvede siyah çürüme görülür.",
        "bakimOnerileri": "Bağı havadar tut, hastalıklı salkım ve yaprakları temizle.",
        "uyarilar": "Meyve kaybına neden olabilir."
      },
      {
        "label": "Grape___Esca_(Black_Measles)",
        "turkceAd": "Üzüm Esca Hastalığı",
        "hastalikTuru": "Mantar hastalığı",
        "risk": "Yüksek",
        "belirtiler": "Yapraklarda damar aralarında sararma ve kahverengileşme görülür.",
        "bakimOnerileri": "Budama aletlerini temizle, hastalıklı dalları uzaklaştır.",
        "uyarilar": "Odunsu dokuyu etkileyebilir."
      },
      {
        "label": "Grape___Leaf_blight_(Isariopsis_Leaf_Spot)",
        "turkceAd": "Üzüm Yaprak Yanıklığı",
        "hastalikTuru": "Mantar hastalığı",
        "risk": "Orta-Yüksek",
        "belirtiler": "Yapraklarda koyu lekeler ve yanık alanlar görülür.",
        "bakimOnerileri": "Enfekte yaprakları temizle, bağ içinde nemi azalt.",
        "uyarilar": "Yaprak dökülmesine sebep olabilir."
      },
      {
        "label": "Grape___healthy",
        "turkceAd": "Sağlıklı Üzüm",
        "hastalikTuru": "Sağlıklı bitki",
        "risk": "Düşük",
        "belirtiler": "Hastalık belirtisi görülmemektedir.",
        "bakimOnerileri": "Bağı havadar tut, yaprak ve salkım kontrolü yap.",
        "uyarilar": "Leke veya çürüme görülürse tekrar analiz yap."
      },
      {
        "label": "Non_Leaf",
        "turkceAd": "Yaprak Değil",
        "hastalikTuru": "Geçersiz görsel",
        "risk": "Yok",
        "belirtiler": "Yüklenen görsel yaprak olarak algılanmadı.",
        "bakimOnerileri": "Net, aydınlık ve sadece yaprağı gösteren fotoğraf yükle.",
        "uyarilar": "Doğru analiz için yaprak fotoğrafı gereklidir."
      },
      {
        "label": "not_leaf",
        "turkceAd": "Yaprak Değil",
        "hastalikTuru": "Geçersiz görsel",
        "risk": "Yok",
        "belirtiler": "Yüklenen görsel yaprak olarak algılanmadı.",
        "bakimOnerileri": "Arka planı sade, yaprağı net görünen fotoğraf kullan.",
        "uyarilar": "Bitki hastalığı analizi için yaprak görüntüsü gerekir."
      },
      {
        "label": "Orange___Haunglongbing_(Citrus_greening)",
        "turkceAd": "Portakal Yeşillenme Hastalığı",
        "hastalikTuru": "Bakteriyel hastalık",
        "risk": "Çok yüksek",
        "belirtiler": "Yapraklarda sararma, damar renk değişimi ve gelişme geriliği görülür.",
        "bakimOnerileri": "Hastalıklı dalları kontrol et, zararlı böceklerle mücadele et.",
        "uyarilar": "Kesin tedavisi zor olabilir, yayılım önlenmelidir."
      },
      {
        "label": "Peach___Bacterial_spot",
        "turkceAd": "Şeftali Bakteriyel Leke",
        "hastalikTuru": "Bakteriyel hastalık",
        "risk": "Orta-Yüksek",
        "belirtiler": "Yapraklarda küçük koyu lekeler ve delikler oluşabilir.",
        "bakimOnerileri": "Yaprakları kuru tut, hastalıklı yaprakları uzaklaştır.",
        "uyarilar": "Nemli havalarda daha hızlı yayılır."
      },
      {
        "label": "Peach___healthy",
        "turkceAd": "Sağlıklı Şeftali",
        "hastalikTuru": "Sağlıklı bitki",
        "risk": "Düşük",
        "belirtiler": "Hastalık belirtisi görülmemektedir.",
        "bakimOnerileri": "Düzenli sulama, budama ve yaprak kontrolü yap.",
        "uyarilar": "Leke veya yaprak dökülmesi başlarsa tekrar analiz yap."
      },
      {
        "label": "Pepper,_bell___Bacterial_spot",
        "turkceAd": "Biber Bakteriyel Leke",
        "hastalikTuru": "Bakteriyel hastalık",
        "risk": "Orta-Yüksek",
        "belirtiler": "Yapraklarda küçük kahverengi lekeler ve sararma görülür.",
        "bakimOnerileri": "Yaprakları ıslatmadan sulama yap, hasta yaprakları temizle.",
        "uyarilar": "Yoğun nemde yayılım artabilir."
      },
      {
        "label": "Pepper,_bell___healthy",
        "turkceAd": "Sağlıklı Biber",
        "hastalikTuru": "Sağlıklı bitki",
        "risk": "Düşük",
        "belirtiler": "Hastalık belirtisi görülmemektedir.",
        "bakimOnerileri": "Dengeli sulama yap, yaprakları düzenli kontrol et.",
        "uyarilar": "Lekelenme başlarsa tekrar analiz yap."
      },
      {
        "label": "Potato___Early_blight",
        "turkceAd": "Patates Erken Yanıklık",
        "hastalikTuru": "Mantar hastalığı",
        "risk": "Orta-Yüksek",
        "belirtiler": "Yaşlı yapraklarda halkalı kahverengi lekeler görülür.",
        "bakimOnerileri": "Alt yaprakları kontrol et, dengeli sulama yap.",
        "uyarilar": "İlerlemesi verimi düşürebilir."
      },
      {
        "label": "Potato___Late_blight",
        "turkceAd": "Patates Geç Yanıklık",
        "hastalikTuru": "Mantar benzeri hastalık",
        "risk": "Çok yüksek",
        "belirtiler": "Yapraklarda koyu lekeler ve hızlı çürüme görülür.",
        "bakimOnerileri": "Nemli ortamdan kaçın, hastalıklı yaprakları uzaklaştır.",
        "uyarilar": "Çok hızlı yayılabilir ve ciddi verim kaybı yapabilir."
      },
      {
        "label": "Potato___healthy",
        "turkceAd": "Sağlıklı Patates",
        "hastalikTuru": "Sağlıklı bitki",
        "risk": "Düşük",
        "belirtiler": "Hastalık belirtisi görülmemektedir.",
        "bakimOnerileri": "Düzenli sulama yap, yaprakları ve gövdeyi kontrol et.",
        "uyarilar": "Yanıklık lekesi görülürse tekrar analiz yap."
      },
      {
        "label": "Raspberry___healthy",
        "turkceAd": "Sağlıklı Ahududu",
        "hastalikTuru": "Sağlıklı bitki",
        "risk": "Düşük",
        "belirtiler": "Hastalık belirtisi görülmemektedir.",
        "bakimOnerileri": "Toprak nemini dengede tut, yaprakları düzenli kontrol et.",
        "uyarilar": "Sararma veya leke görülürse tekrar analiz yap."
      },
      {
        "label": "Soybean___healthy",
        "turkceAd": "Sağlıklı Soya",
        "hastalikTuru": "Sağlıklı bitki",
        "risk": "Düşük",
        "belirtiler": "Hastalık belirtisi görülmemektedir.",
        "bakimOnerileri": "Düzenli kontrol yap, aşırı sulamadan kaçın.",
        "uyarilar": "Yaprak lekesi oluşursa tekrar analiz yap."
      },
      {
        "label": "Squash___Powdery_mildew",
        "turkceAd": "Kabak Külleme Hastalığı",
        "hastalikTuru": "Mantar hastalığı",
        "risk": "Orta-Yüksek",
        "belirtiler": "Yapraklarda beyaz toz şeklinde tabaka oluşur.",
        "bakimOnerileri": "Bitkiler arasında hava akışı bırak, yaprakları ıslatma.",
        "uyarilar": "Yayılırsa yapraklar kuruyabilir."
      },
      {
        "label": "Strawberry___Leaf_scorch",
        "turkceAd": "Çilek Yaprak Yanıklığı",
        "hastalikTuru": "Mantar hastalığı",
        "risk": "Orta",
        "belirtiler": "Yaprak kenarlarında kahverengi yanık lekeleri görülür.",
        "bakimOnerileri": "Hasta yaprakları temizle, bitkiyi fazla nemli bırakma.",
        "uyarilar": "Yaprak kaybı bitki gelişimini zayıflatabilir."
      },
      {
        "label": "Strawberry___healthy",
        "turkceAd": "Sağlıklı Çilek",
        "hastalikTuru": "Sağlıklı bitki",
        "risk": "Düşük",
        "belirtiler": "Hastalık belirtisi görülmemektedir.",
        "bakimOnerileri": "Toprağı nemli tut, yaprakları düzenli kontrol et.",
        "uyarilar": "Yanık veya leke görülürse tekrar analiz yap."
      },
      {
        "label": "Tomato___Bacterial_spot",
        "turkceAd": "Domates Bakteriyel Leke",
        "hastalikTuru": "Bakteriyel hastalık",
        "risk": "Orta-Yüksek",
        "belirtiler": "Yapraklarda küçük koyu lekeler ve sararma görülür.",
        "bakimOnerileri": "Yaprakları kuru tut, hasta yaprakları uzaklaştır.",
        "uyarilar": "Nemli ortamda hızlı yayılabilir."
      },
      {
        "label": "Tomato___Early_blight",
        "turkceAd": "Domates Erken Yanıklık",
        "hastalikTuru": "Mantar hastalığı",
        "risk": "Orta-Yüksek",
        "belirtiler": "Alt yapraklarda kahverengi lekeler ve sararma görülür.",
        "bakimOnerileri": "Alt yaprakları temizle, yaprakları ıslatmadan sulama yap.",
        "uyarilar": "Hastalık yayılırsa verim kaybı oluşabilir."
      },
      {
        "label": "Tomato___Late_blight",
        "turkceAd": "Domates Geç Yanıklık",
        "hastalikTuru": "Mantar benzeri hastalık",
        "risk": "Çok yüksek",
        "belirtiler": "Yapraklarda koyu lekeler ve hızlı çürüme görülür.",
        "bakimOnerileri": "Nemli ortamdan kaçın, hastalıklı yaprakları uzaklaştır.",
        "uyarilar": "Çok hızlı yayılabilir."
      },
      {
        "label": "Tomato___Leaf_Mold",
        "turkceAd": "Domates Yaprak Küfü",
        "hastalikTuru": "Mantar hastalığı",
        "risk": "Orta-Yüksek",
        "belirtiler": "Yaprak altlarında küf tabakası ve sarı lekeler görülür.",
        "bakimOnerileri": "Serayı havalandır, yaprakların ıslak kalmasını önle.",
        "uyarilar": "Kapalı ve nemli ortamda hızla yayılır."
      },
      {
        "label": "Tomato___Septoria_leaf_spot",
        "turkceAd": "Domates Septoria Yaprak Lekesi",
        "hastalikTuru": "Mantar hastalığı",
        "risk": "Orta-Yüksek",
        "belirtiler": "Yapraklarda küçük yuvarlak gri-kahverengi lekeler oluşur.",
        "bakimOnerileri": "Alt yaprakları temizle, toprak sıçramasını azalt.",
        "uyarilar": "Erken müdahale edilmezse yaprak dökülmesi olabilir."
      },
      {
        "label": "Tomato___Spider_mites Two-spotted_spider_mite",
        "turkceAd": "Domates Kırmızı Örümcek Akarı",
        "hastalikTuru": "Zararlı akar problemi",
        "risk": "Orta-Yüksek",
        "belirtiler": "Yapraklarda sarı beneklenme, ağ oluşumu ve kuruma görülebilir.",
        "bakimOnerileri": "Yaprak altlarını kontrol et, bitkiyi strese sokma.",
        "uyarilar": "Kuru ve sıcak ortamda çoğalması hızlanır."
      },
      {
        "label": "Tomato___Target_Spot",
        "turkceAd": "Domates Hedef Lekesi",
        "hastalikTuru": "Mantar hastalığı",
        "risk": "Orta-Yüksek",
        "belirtiler": "Yapraklarda hedef tahtasına benzeyen halkalı lekeler görülür.",
        "bakimOnerileri": "Hasta yaprakları uzaklaştır, bitkiler arası mesafeyi koru.",
        "uyarilar": "İlerlemesi meyve kalitesini düşürebilir."
      },
      {
        "label": "Tomato___Tomato_Yellow_Leaf_Curl_Virus",
        "turkceAd": "Domates Sarı Yaprak Kıvırcıklık Virüsü",
        "hastalikTuru": "Viral hastalık",
        "risk": "Çok yüksek",
        "belirtiler": "Yapraklarda sararma, kıvrılma ve bitkide gelişme geriliği görülür.",
        "bakimOnerileri": "Beyaz sinek kontrolü yap, hasta bitkiyle teması azalt.",
        "uyarilar": "Virüslerde kesin tedavi yoktur, yayılım önlenmelidir."
      },
      {
        "label": "Tomato___Tomato_mosaic_virus",
        "turkceAd": "Domates Mozaik Virüsü",
        "hastalikTuru": "Viral hastalık",
        "risk": "Yüksek",
        "belirtiler": "Yapraklarda mozaik desen ve gelişme geriliği görülür.",
        "bakimOnerileri": "Ekipman hijyenine dikkat et, hasta bitkiyle teması azalt.",
        "uyarilar": "Virüslerde kesin tedavi yoktur, yayılım önlenmelidir."
      },
      {
        "label": "Tomato___healthy",
        "turkceAd": "Sağlıklı Domates",
        "hastalikTuru": "Sağlıklı bitki",
        "risk": "Düşük",
        "belirtiler": "Hastalık belirtisi görülmemektedir.",
        "bakimOnerileri": "Dengeli sulama yap, yaprakları düzenli kontrol et.",
        "uyarilar": "Leke, sararma veya kıvrılma görülürse tekrar analiz yap."
      },
    ];

    for (final h in hastaliklar) {
      await hastalikEkle(
        label: h["label"]!,
        turkceAd: h["turkceAd"]!,
        hastalikTuru: h["hastalikTuru"]!,
        risk: h["risk"]!,
        belirtiler: h["belirtiler"]!,
        tedaviPlani: _hastaligaOzelTedaviPlani(h["label"]!),
        bakimOnerileri: h["bakimOnerileri"]!,
        uyarilar: h["uyarilar"]!,
      );
    }
  }
  String _hastaligaOzelTedaviPlani(String label) {
    switch (label) {
      case "Tomato___Bacterial_spot":
        return _bakteriyelTedaviPlani("Domates bakteriyel leke");

      case "Tomato___Tomato_Yellow_Leaf_Curl_Virus":
        return _virusTedaviPlani("Domates sarı yaprak kıvırcıklık virüsü");

      case "Tomato___Tomato_mosaic_virus":
        return _virusTedaviPlani("Domates mozaik virüsü");

      case "Tomato___Spider_mites Two-spotted_spider_mite":
        return _zararliTedaviPlani("Domates kırmızı örümcek akarı");

      case "Orange___Haunglongbing_(Citrus_greening)":
        return _bakteriyelTedaviPlani("Portakal yeşillenme hastalığı");

      case "Peach___Bacterial_spot":
        return _bakteriyelTedaviPlani("Şeftali bakteriyel leke");

      case "Pepper,_bell___Bacterial_spot":
        return _bakteriyelTedaviPlani("Biber bakteriyel leke");

      case "Apple___healthy":
      case "Blueberry___healthy":
      case "Cherry_(including_sour)___healthy":
      case "Corn_(maize)___healthy":
      case "Grape___healthy":
      case "Peach___healthy":
      case "Pepper,_bell___healthy":
      case "Potato___healthy":
      case "Raspberry___healthy":
      case "Soybean___healthy":
      case "Strawberry___healthy":
      case "Tomato___healthy":
        return _saglikliTedaviPlani();

      case "Non_Leaf":
      case "not_leaf":
        return _yaprakDegilTedaviPlani();

      default:
        return _mantarTedaviPlani(label);
    }
  }

  String _mantarTedaviPlani(String hastalikAdi) {
    return """
1. Gün: $hastalikAdi belirtisi görülen yaprakları kontrol et.
2. Gün: Hastalıklı yaprakları buda ve uzaklaştır.
3. Gün: Bitki çevresindeki döküntüleri temizle.
4. Gün: Sulamayı sabah saatlerinde ve toprağa yakın yap.
5. Gün: Bitkiyi havalandır, sık yaprakları seyrelt.
6. Gün: Yeni leke oluşumu var mı kontrol et.
7. Gün: Uygun mantar ilacı veya biyolojik ürün için etiket talimatına göre uygulama yap.
8. Gün: Yaprakları ıslatmamaya dikkat et.
9. Gün: Toprak nemini kontrol et.
10. Gün: Yeni hastalıklı yaprak varsa temizle.
11. Gün: Bitkinin genel rengini ve gelişimini kontrol et.
12. Gün: Gerekirse uzman önerisiyle ikinci uygulama planla.
13. Gün: Sağlıklı yapraklarda yayılım var mı gözlemle.
14. Gün: Hava akışını artır, bakım koşullarını düzenle.
15. Gün: Tedavi sonucunu değerlendir; yayılım sürüyorsa ziraat uzmanına danış.
""";
  }

  String _bakteriyelTedaviPlani(String hastalikAdi) {
    return """
1. Gün: $hastalikAdi belirtilerini taşıyan yaprakları tespit et.
2. Gün: Hastalıklı yaprakları temizle.
3. Gün: Bitkiyi diğer bitkilerden mümkünse ayır.
4. Gün: Sulamayı sadece topraktan yap, yaprakları ıslatma.
5. Gün: Bahçe makası ve ekipmanları temizle.
6. Gün: Yeni leke oluşumunu kontrol et.
7. Gün: Uzman önerisiyle bakırlı koruyucu ürünleri değerlendir.
8. Gün: Bitki çevresindeki nemi azalt.
9. Gün: Hasta bitki artıklarını ortamdan uzaklaştır.
10. Gün: Yaprak altlarını kontrol et.
11. Gün: Yayılım durdu mu gözlemle.
12. Gün: Gereksiz kimyasal kullanma.
13. Gün: Sağlıklı yaprakları korumaya odaklan.
14. Gün: Bulaşma devam ediyorsa uzman desteği al.
15. Gün: Tedavi ve izolasyon sonucunu değerlendir.
""";
  }

  String _virusTedaviPlani(String hastalikAdi) {
    return """
1. Gün: $hastalikAdi belirtisi olan bitkiyi işaretle.
2. Gün: Bitkiyi diğerlerinden ayır.
3. Gün: Zararlı böcek taşıyıcılarını kontrol et.
4. Gün: Ekipman ve elleri temiz tut.
5. Gün: Hastalıklı yapraklarla teması azalt.
6. Gün: Yayılım var mı kontrol et.
7. Gün: Virüslerde kesin tedavi olmadığını unut, yayılımı önlemeye odaklan.
8. Gün: Beyaz sinek ve yaprak biti gibi taşıyıcıları izle.
9. Gün: Ağır hastalıklı bitkileri ortamdan uzaklaştırmayı değerlendir.
10. Gün: Sağlıklı bitkileri ayrı ekipmanla kontrol et.
11. Gün: Yeni belirtiler oluştu mu gözlemle.
12. Gün: Sulama ve gübreleme stresini azalt.
13. Gün: Bitkiler arası teması azalt.
14. Gün: Bölgesel uzman önerisi al.
15. Gün: Yayılım sürüyorsa hasta bitkiyi imha etmeyi değerlendir.
""";
  }
}
String _zararliTedaviPlani(String hastalikAdi) {
  return """
1. Gün: $hastalikAdi belirtisi olan yaprakları dikkatlice incele.
2. Gün: Yaprak altlarında zararlı, yumurta veya ağ oluşumu var mı kontrol et.
3. Gün: Çok zarar görmüş yaprakları temizle.
4. Gün: Bitkiyi diğer sağlıklı bitkilerden mümkünse ayır.
5. Gün: Bitkinin susuz kalmasını önle, bakım stresini azalt.
6. Gün: Zararlı yoğunluğu arttı mı kontrol et.
7. Gün: Uygun doğal mücadele yöntemlerini değerlendir.
8. Gün: Yaprak altlarını tekrar kontrol et.
9. Gün: Ortam çok kuruysa nem dengesini düzenle.
10. Gün: Gerekirse uzman önerisiyle uygun ilaç kullan.
11. Gün: Yeni yapraklarda zarar belirtisi var mı kontrol et.
12. Gün: Bitkinin genel gelişimini gözlemle.
13. Gün: Zararlı yayılımı devam ediyorsa müdahaleyi artır.
14. Gün: Genel sağlık durumunu değerlendir.
15. Gün: İyileşme yoksa ziraat uzmanına danış.
""";
}

String _saglikliTedaviPlani() {
  return """
1. Gün: Bitkinin yapraklarını genel olarak kontrol et.
2. Gün: Toprak nemini kontrol et.
3. Gün: Aşırı sulama yapmamaya dikkat et.
4. Gün: Bitkinin yeterli ışık aldığından emin ol.
5. Gün: Kuruyan veya zarar gören yaprakları temizle.
6. Gün: Yaprak altında böcek veya leke var mı incele.
7. Gün: Bitkinin gövde ve yaprak gelişimini gözlemle.
8. Gün: Yapraklarda sararma veya leke oluşumu var mı kontrol et.
9. Gün: Toprak yüzeyini hafifçe havalandır.
10. Gün: Bitkinin çevresindeki yabancı otları temizle.
11. Gün: Aşırı nem oluşmasını engelle.
12. Gün: Sulama düzenini tekrar kontrol et.
13. Gün: Gerekirse destekleyici bakım yap.
14. Gün: Genel sağlık durumunu değerlendir.
15. Gün: Bitki sağlıklı görünüyorsa normal bakıma devam et.
""";
}

String _yaprakDegilTedaviPlani() {
  return """
1. Gün: Yeni ve net bir yaprak fotoğrafı çek.
2. Gün: Fotoğrafta sadece yaprağın görünmesine dikkat et.
3. Gün: Arka planın sade olmasına dikkat et.
4. Gün: Fotoğrafı iyi ışıkta çek.
5. Gün: Bulanık fotoğraf kullanma.
6. Gün: Yaprağın tamamının kadrajda olmasına dikkat et.
7. Gün: Yaprağın üst yüzeyini net göster.
8. Gün: Gerekirse yaprağın alt yüzeyini de fotoğraflandır.
9. Gün: Fotoğrafı tekrar analiz et.
10. Gün: Sonuç yine hatalıysa farklı açıdan fotoğraf çek.
11. Gün: Bitkide gerçek hastalık belirtisi varsa yakın çekim yap.
12. Gün: Çok uzak çekimlerden kaçın.
13. Gün: Tek yaprak odaklı fotoğraf kullan.
14. Gün: Analiz sonucunu tekrar kontrol et.
15. Gün: Doğru yaprak görüntüsüyle yeniden hastalık analizi yap.
""";
}