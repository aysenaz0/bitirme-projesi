import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'doktor_secim_page.dart';

class OneriPage extends StatefulWidget {
  final String sikayetMetni;
  final String hastaAdSoyad;
  final String hastaId;
  final int yas;
  final String cinsiyet;

  const OneriPage({
    super.key,
    required this.sikayetMetni,
    required this.hastaAdSoyad,
    required this.hastaId,
    required this.yas,
    required this.cinsiyet,
  });

  @override
  State<OneriPage> createState() => _OneriPageState();
}

class _OneriPageState extends State<OneriPage> {
  String _gizliAciliyet = "Yükleniyor...";

  // GEMİNİ KLİNİK ÖNERİSİ İÇİN EKLENEN DEĞİŞKENLER
  String _onerilenPoliklinik = "";
  String? _alternatifPoliklinik;
  String _klinikGerekce = "";

  bool aciliyetYukleniyor = true;

  @override
  void initState() {
    super.initState();
    _yapayZekaIleAnalizEt();
  }

  Future<void> _yapayZekaIleAnalizEt() async {
    try {
      final url = Uri.parse(
        kIsWeb
            ? 'http://127.0.0.1:5000/predict_urgency'
            : 'http://172.20.36.92:5000/predict_urgency',
      );

      final cevap = await http.post(
        url,
        headers: {"Content-Type": "application/json"},
        body: jsonEncode({
          "sikayet": widget.sikayetMetni,
          "sikayetler": [widget.sikayetMetni],
          "yas": widget.yas,
          "cinsiyet": widget.cinsiyet,
        }),
      );

      if (cevap.statusCode == 200) {
        final veri = jsonDecode(cevap.body);

        if (mounted) {
          setState(() {
            _gizliAciliyet = veri['aciliyet'] ?? "NORMAL";
            _onerilenPoliklinik = veri['onerilen_poliklinik'] ?? "";
            _alternatifPoliklinik = veri['alternatif_poliklinik'];
            _klinikGerekce = veri['gerekce'] ?? "";
            aciliyetYukleniyor = false;
          });
        }
      } else {
        throw Exception(
          "API yanıt vermedi: ${cevap.statusCode}",
        );
      }
    } catch (e) {
      print("Yapay Zeka Bağlantı Hatası: $e");

      if (mounted) {
        setState(() {
          _gizliAciliyet = "NORMAL";
          aciliyetYukleniyor = false;
        });
      }
    }
  }

  Color _aciliyetKartRengi() {
    if (_gizliAciliyet == "COK_ACIL") return Colors.red.shade700;
    if (_gizliAciliyet == "ACIL") return Colors.orange.shade800;
    return Colors.teal.shade700;
  }

  Widget _buildAciliyetBilgiKart() {
    String ustBaslik = "";
    String anaBaslik = "";
    String aciklama = "";

    Color kartRengi = _aciliyetKartRengi();
    Color arkaPlanRengi = Colors.teal.shade50;
    IconData ikon = Icons.info_outline;

    if (_gizliAciliyet == "COK_ACIL") {
      ustBaslik = "Öncelikli sağlık değerlendirmesi";
      anaBaslik = "ÖNCELİKLİ DEĞERLENDİRME";

      aciklama =
          "Şikâyetlerinizin bir sağlık uzmanı tarafından "
          "gecikmeden değerlendirilmesi önerilir. "
          "Belirtileriniz şiddetliyse veya hızla kötüleşiyorsa "
          "acil sağlık hizmetine başvurun.";

      arkaPlanRengi = Colors.red.shade50;
      ikon = Icons.warning_amber_rounded;
    } else if (_gizliAciliyet == "ACIL") {
      ustBaslik = "Öncelikli değerlendirme";
      anaBaslik = "ÖNCELİKLİ";

      aciklama =
          "Şikâyetleriniz daha erken değerlendirme "
          "gerektirebilir. Uygun öncelikli randevu "
          "seçeneklerini inceleyebilirsiniz.";

      arkaPlanRengi = Colors.orange.shade50;
      ikon = Icons.priority_high_rounded;
    } else {
      ustBaslik = "Standart randevu önceliği";
      anaBaslik = "NORMAL";

      aciklama =
          "Şikâyetleriniz değerlendirilmiştir. Standart "
          "randevu planlaması kapsamında devam edebilirsiniz.";

      arkaPlanRengi = Colors.teal.shade50;
      ikon = Icons.check_circle_outline_rounded;
    }

    return Card(
      margin: const EdgeInsets.symmetric(
        horizontal: 15,
        vertical: 8,
      ),
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(15),
        side: BorderSide(
          color: kartRengi.withOpacity(0.4),
          width: 1.5,
        ),
      ),
      color: arkaPlanRengi,
      surfaceTintColor: Colors.transparent,
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  ikon,
                  color: kartRengi,
                  size: 28,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        ustBaslik,
                        style: TextStyle(
                          fontSize: 12,
                          color: kartRengi,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        anaBaslik,
                        style: TextStyle(
                          fontSize: 16,
                          color: kartRengi,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              aciklama,
              style: const TextStyle(
                fontSize: 13,
                color: Colors.black87,
                height: 1.3,
              ),
            ),
            const Divider(height: 20),
            const Text(
              "* Yapılan tahmin tek başına kişinin "
              "tıbbi durumunu belirlemez.",
              style: TextStyle(
                fontSize: 12,
                fontStyle: FontStyle.italic,
                color: Color.fromARGB(255, 94, 93, 93),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // GEMİNİ KLİNİK / POLİKLİNİK ÖNERİ KARTI (AYRI KART)
  Widget _buildPoliklinikOneriKart() {
    if (_onerilenPoliklinik.isEmpty) {
      return const SizedBox.shrink();
    }

    Color vurguRengi = _aciliyetKartRengi();

    return Card(
      margin: const EdgeInsets.symmetric(
        horizontal: 15,
        vertical: 8,
      ),
      elevation: 2,
      color: Colors.white,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(15),
        side: BorderSide(
          color: vurguRengi.withOpacity(0.35),
          width: 1.2,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.local_hospital_rounded,
                  color: vurguRengi,
                  size: 26,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        "Önerilen Poliklinik",
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: Colors.black54,
                        ),
                      ),
                      Text(
                        _onerilenPoliklinik,
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: vurguRengi,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            if (_alternatifPoliklinik != null &&
                _alternatifPoliklinik!.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(
                "Alternatif Birim: $_alternatifPoliklinik",
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: Colors.black54,
                ),
              ),
            ],
            if (_klinikGerekce.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(
                _klinikGerekce,
                style: const TextStyle(
                  fontSize: 13,
                  color: Colors.black87,
                  height: 1.35,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Öneri ve Aciliyet Analizi"),
        backgroundColor: Colors.teal.shade50,
      ),
      body: aciliyetYukleniyor
          ? const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CircularProgressIndicator(color: Colors.teal),
                  SizedBox(height: 16),
                  Text(
                    "Şikayetiniz analiz ediliyor, lütfen bekleyin...",
                    style: TextStyle(color: Colors.grey),
                  ),
                ],
              ),
            )
          : Column(
              children: [
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.only(top: 10),
                    child: Column(
                      children: [
                        _buildAciliyetBilgiKart(),
                        _buildPoliklinikOneriKart(),
                      ],
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(20),
                  child: SizedBox(
                    width: double.infinity,
                    height: 55,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.teal,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(15),
                        ),
                      ),
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => DoktorSecimPage(
                              hastaAdSoyad: widget.hastaAdSoyad,
                              hastaId: widget.hastaId,
                              sikayetMetni: widget.sikayetMetni,
                              yas: widget.yas,
                              cinsiyet: widget.cinsiyet,
                              aciliyet: _gizliAciliyet,
                              onerilenPoliklinik: _onerilenPoliklinik,
                              alternatifPoliklinik: _alternatifPoliklinik,
                              klinikGerekce: _klinikGerekce,
                            ),
                          ),
                        );
                      },
                      child: const Text(
                        "Poliklinik ve Doktor Seç",
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
    );
  }
}
