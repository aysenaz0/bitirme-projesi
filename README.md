# Bitirme Projesi — Aciliyet Öncelikli Hasta Randevu Sistemi

**hasta_randevu**, hastaların şikâyetlerini doğal dilde yazarak **aciliyet seviyesine göre önceliklendirilmiş** randevu almasını sağlayan, **Flutter** ve **Cloud Firestore** tabanlı bir mobil/web randevu sistemidir.

Hastanın girdiği şikâyet metni, yaş ve cinsiyet bilgileri bir backend API üzerinden analiz edilir; sistem hastayı **3 aciliyet seviyesinden** (`NORMAL`, `ACIL`, `COK_ACIL`) birine ayırır, uygun **poliklinik önerisi** sunar ve randevu saat şablonlarını bu önceliğe göre dinamik olarak açar.

---

## Temel Özellikler

- **Karşılama & Çoklu Giriş (`welcome_page.dart`)**
  - Kayıtlı hasta girişi, yeni hesap oluşturma ve **misafir girişi** seçenekleri.
- **Kimlik Doğrulama & Şifre Sıfırlama (`login_page.dart`, `register_page.dart`)**
  - TC Kimlik No, Ad Soyad ve **SHA-256** ile özetlenmiş (hash) şifre doğrulaması (`crypto` paketi).
  - Kayıtlı TC Kimlik No ve telefon numarası eşleşmesi üzerinden **Şifremi Unuttum?** akışı.
- **Ana Menü ve Randevu Yönetimi (`ana_menu_page.dart`)**
  - Yeni randevu alma, bugünden itibaren aktif randevuları tarihe göre sıralı görüntüleme ve randevu iptal etme.
- **Serbest Metin Şikâyet ve Profil Girişi (`sikayet_page.dart`)**
  - Belirtilerin doğal cümlelerle girilebildiği şikâyet alanı (maks. 300 karakter), doğum yılından otomatik yaş hesabı ve cinsiyet seçimi.
- **Aciliyet Analizi ve Poliklinik Önerisi (`oneri_page.dart`)**
  - Şikâyet, yaş ve cinsiyet bilgilerini `POST /predict_urgency` uç noktasına göndererek:
    - Aciliyet seviyesi (`NORMAL`, `ACIL`, `COK_ACIL`)
    - Önerilen poliklinik ve varsa alternatif birim
    - Kısa klinik gerekçe
  - Sonuçlar renk kodlu kartlarda gösterilir ve bilgilendirmenin tıbbi teşhis yerine geçmediği açıkça belirtilir.
- **Poliklinik ve Doktor Seçimi (`doktor_secim_page.dart`)**
  - Firestore `doktorlar` koleksiyonundaki aktif doktorlardan branşları dinamik olarak çıkarır.
  - Önerilen polikliniği normalize ederek otomatik eşleştirir ve seçer.
  - Aynı doktorla mevcut bir randevu varsa mükerrer randevuyu engeller.
- **Aciliyete Göre Dinamik Saat Yönetimi (`randevu_page.dart`)**
  - Hafta sonları kapalıdır (`DatePicker` sadece hafta içi günlere izin verir).
  - Firestore `saat_sablonlari` koleksiyonu hastanın aciliyet seviyesine göre filtrelenir:
    - `NORMAL` → Sadece `NORMAL` saat şablonları
    - `ACIL` → `ACIL` ve `NORMAL` saat şablonları
    - `COK_ACIL` → `COK_ACIL`, `ACIL` ve `NORMAL` saat şablonları
  - **Öncelikli Alan Açma (Erteleme):** `ACIL` veya `COK_ACIL` bir hasta için seçilen günde boş saat kalmazsa, o gündeki en erken `NORMAL` randevuyu Firestore'dan kaldırarak öncelikli hastaya alan açar ve ertelenen hastanın kayıtlı telefonuna SMS uygulamasını (`url_launcher`) önceden hazırlanmış mesajla açar.
- **Randevu Özeti ve Onay (`ozet_page.dart`)**
  - Doktor, branş, tarih, saat ve şikâyet bilgilerini özetler; onaylandığında randevuyu `randevular` koleksiyonuna `serverTimestamp` ile kaydeder.

---

## Uygulama Akışı

```text
WelcomePage (Giriş / Kayıt / Misafir)
        │
        ▼
   AnaMenuPage (Randevu Al / Kontrol Et / İptal Et)
        │
        ▼
   SikayetPage (Serbest metin şikâyet + yaş + cinsiyet)
        │
        ▼
    OneriPage (POST /predict_urgency → Aciliyet + Poliklinik Önerisi)
        │
        ▼
 DoktorSecimPage (Önerilen branşın eşleştirilmesi + doktor seçimi)
        │
        ▼
   RandevuPage (Aciliyete göre filtrelenen tarih/saat seçimi)
        │
        ▼
    OzetPage (Özet ve Firestore'a kayıt)
```

---

## Firestore Veri Yapısı

Uygulamanın kullandığı temel koleksiyonlar:

| Koleksiyon | Açıklama |
|---|---|
| `hastalar` | Hasta kayıtları (`tc_no`, `ad_soyad`, SHA-256 `sifre`, `olusturulma_tarihi`) |
| `hastalar_iletisim` | İletişim ve şifre sıfırlama bilgileri (`hasta_id`, `ad_soyad`, `telefon`) |
| `doktorlar` | Aktif doktor listesi (`ad`, `brans`, `aktif`) |
| `saat_sablonlari` | Aciliyet tipine göre saat slotları (`saat`, `aciliyet_tipi`) |
| `randevular` | Oluşturulan randevular (`hasta_id`, `hasta_ad`, `doktor_id`, `doktor_ad`, `brans`, `tarih`, `saat`, `aciliyet`, `sikayetler`, `kayit_tarihi`) |

---

## Proje Yapısı

```text
bitirme_projesi/
└── hasta_randevu/
    ├── pubspec.yaml
    └── lib/
        ├── main.dart               # Uygulama başlangıcı, Firebase ve TR yerelleştirme
        ├── welcome_page.dart       # Karşılama ve misafir girişi
        ├── login_page.dart         # Giriş ve şifre sıfırlama
        ├── register_page.dart      # Yeni hasta kaydı
        ├── ana_menu_page.dart      # Ana menü, randevu kontrol ve iptal
        ├── sikayet_page.dart       # Şikâyet, doğum yılı ve cinsiyet girişi
        ├── oneri_page.dart         # API üzerinden aciliyet ve poliklinik önerisi
        ├── doktor_secim_page.dart  # Dinamik poliklinik ve doktor seçimi
        ├── randevu_page.dart       # Aciliyete göre saat filtreleme ve öncelikli erteleme
        └── ozet_page.dart          # Randevu özeti ve onaylama
```

---

## Kullanılan Teknolojiler

- **Frontend / Mobil:** Flutter, Dart (`Material 3`, Türkçe yerelleştirme `flutter_localizations`)
- **Veritabanı:** Firebase Core, Cloud Firestore
- **Yardımcı Paketler:** `http`, `crypto` (SHA-256), `url_launcher` (SMS yönlendirme)
- **Harici Servis:** Aciliyet ve poliklinik önerisi üreten HTTP API (`/predict_urgency`)

---

## Kurulum ve Çalıştırma

> **Önemli Not:** Güvenlik nedeniyle Firebase yapılandırma dosyaları (`firebase_options.dart`, `google-services.json`, `.firebaserc`, `firebase.json`) ve yerel makine ayarları (`android/local.properties`) bu depoya **dahil edilmemiştir**. Ayrıca `/predict_urgency` uç noktasını sunan backend servisi bu depoda yer almamaktadır.

1. Depoyu klonlayın ve Flutter klasörüne geçin:
   ```bash
   git clone https://github.com/aysenaz0/bitirme-projesi.git
   cd bitirme-projesi/hasta_randevu
   ```
2. Bağımlılıkları yükleyin:
   ```bash
   flutter pub get
   ```
3. Kendi Firebase projenizi bağlayıp `lib/firebase_options.dart` ve Android için `android/app/google-services.json` dosyalarını oluşturun:
   ```bash
   flutterfire configure
   ```
4. `lib/oneri_page.dart` içindeki API adresini kendi `/predict_urgency` backend servisinizin URL'si ile güncelleyin.
   - Beklenen istek (JSON):
     ```json
     {
       "sikayet": "Şikâyet metni...",
       "sikayetler": ["Şikâyet metni..."],
       "yas": 30,
       "cinsiyet": "Kadın"
     }
     ```
   - Beklenen yanıt (JSON):
     ```json
     {
       "aciliyet": "NORMAL | ACIL | COK_ACIL",
       "onerilen_poliklinik": "Dahiliye",
       "alternatif_poliklinik": "Acil Servis",
       "gerekce": "Kısa değerlendirme açıklaması"
     }
     ```
5. Uygulamayı başlatın:
   ```bash
   flutter run
   ```

---

## Güvenlik ve Geliştirme Notları

- Bu proje akademik/bitirme projesi prototipi olarak geliştirilmiştir.
- Üretim ortamında kullanılmadan önce kimlik doğrulamanın Firebase Authentication ile güçlendirilmesi, Firestore Security Rules kurallarının sıkılaştırılması ve API tarafının HTTPS üzerinden sunulması önerilir.
- Aciliyet tahmini yalnızca randevu önceliklendirmesi amacıyla kullanılır; **tıbbi teşhis yerine geçmez**.
