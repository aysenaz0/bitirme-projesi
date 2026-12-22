import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'randevu_page.dart';

class DoktorSecimPage extends StatefulWidget {
  final String hastaAdSoyad;
  final String hastaId;
  final String sikayetMetni;
  final int yas;
  final String cinsiyet;
  final String aciliyet;
  final String onerilenPoliklinik;
  final String? alternatifPoliklinik;
  final String klinikGerekce;

  const DoktorSecimPage({
    super.key,
    required this.hastaAdSoyad,
    required this.hastaId,
    required this.sikayetMetni,
    required this.yas,
    required this.cinsiyet,
    required this.aciliyet,
    required this.onerilenPoliklinik,
    this.alternatifPoliklinik,
    this.klinikGerekce = "",
  });

  @override
  State<DoktorSecimPage> createState() => _DoktorSecimPageState();
}

class _DoktorSecimPageState extends State<DoktorSecimPage> {
  List<Map<String, dynamic>> tumDoktorlar = []; // Firebase'den gelen ham liste
  List<String> poliklinikler = []; // Doktorlardan ay ayıkladığımız benzersiz branşlar
  List<Map<String, dynamic>> filtrelenmisDoktorlar = []; // Seçilen poliklinikteki doktorlar

  String? secilenPoliklinik;
  Map<String, dynamic>? secilenDoktor;
  bool yukleniyor = true;

  // Firebase'den doktorları çekme fonksiyonu
  Future<void> doktorlariGetir() async {
    try {
      final sorgu = await FirebaseFirestore.instance
          .collection('doktorlar')
          .where('aktif', isEqualTo: true)
          .get();

      setState(() {
        tumDoktorlar = sorgu.docs.map((doc) {
          var veri = doc.data();
          veri['id'] = doc.id;
          return veri;
        }).toList();

        // 🧠 SİHİRLİ NOKTA: Tüm aktif doktorların branşlarını alıp benzersiz bir liste yapıyoruz
        Set<String> bransSeti = {};
        for (var doc in tumDoktorlar) {
          if (doc['brans'] != null) {
            bransSeti.add(doc['brans'].toString());
          }
        }
        poliklinikler = bransSeti.toList()..sort(); // Alfabetik sıralama yapıyoruz

        final eslesen = _poliklinikEslesmesiniBul(
          widget.onerilenPoliklinik,
          poliklinikler,
        );
        if (eslesen != null) {
          secilenPoliklinik = eslesen;
          filtrelenmisDoktorlar = tumDoktorlar
              .where((doc) => doc['brans'].toString() == eslesen)
              .toList();
        }
        
        yukleniyor = false;
      });
    } catch (e) {
      print("Firebase hata: $e");
      setState(() => yukleniyor = false);
    }
  }

  String _normalize(String s) => s
      .trim()
      .replaceAll('İ', 'i')
      .replaceAll('I', 'i')
      .replaceAll('ı', 'i')
      .toLowerCase();

  String? _poliklinikEslesmesiniBul(String oneri, List<String> liste) {
    final temizOneri = _normalize(oneri);
    if (temizOneri.isEmpty) return null;

    for (final brans in liste) {
      if (_normalize(brans) == temizOneri) {
        return brans;
      }
    }

    final parcalar = temizOneri
        .replaceAll('(', ',')
        .replaceAll(')', '')
        .split(',')
        .map((e) => e.trim())
        .where((e) => e.length >= 3)
        .toList();

    for (final brans in liste) {
      final temizBrans = _normalize(brans);
      if (temizBrans.contains(temizOneri) || temizOneri.contains(temizBrans)) {
        return brans;
      }
      for (final parca in parcalar) {
        if (temizBrans.contains(parca) || parca.contains(temizBrans)) {
          return brans;
        }
      }
    }

    return null;
  }

  // Poliklinik değiştiğinde doktorları filtreleyen fonksiyon
  void _poliklinikDegisti(String? yeniPoliklinik) {
    setState(() {
      secilenPoliklinik = yeniPoliklinik;
      secilenDoktor = null; 
      if (yeniPoliklinik != null) {
        filtrelenmisDoktorlar = tumDoktorlar
            .where((doc) => doc['brans'].toString() == yeniPoliklinik)
            .toList();
      } else {
        filtrelenmisDoktorlar = [];
      }
    });
  }

  @override
  void initState() {
    super.initState();
    doktorlariGetir();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Poliklinik ve Doktor Seçimi"),
        backgroundColor: Colors.teal.shade100,
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            const ListTile(
              leading: Icon(Icons.local_hospital, color: Colors.teal),
              title: Text("Lütfen önce poliklinik, ardından doktor seçimi yapınız."),
            ),
            if (widget.onerilenPoliklinik.isNotEmpty) ...[
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: Colors.teal.withOpacity(0.08),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: Colors.teal.shade200),
                ),
                child: Text(
                  "Önerilen Poliklinik: ${widget.onerilenPoliklinik}",
                  style: const TextStyle(
                    color: Colors.teal,
                    fontWeight: FontWeight.w600,
                    fontSize: 13,
                  ),
                ),
              ),
            ],
            const SizedBox(height: 20),
            
            if (yukleniyor)
              const Center(child: CircularProgressIndicator(color: Colors.teal))
            else ...[
              // ================= 1. DROPDOWN: POLİKLİNİK SEÇİMİ =================
              DropdownButtonFormField<String>(
                isExpanded: true,
                value: secilenPoliklinik,
                hint: const Text("Bir poliklinik (branş) seçin"),
                decoration: InputDecoration(
                  labelText: "Poliklinikler",
                  filled: true,
                  fillColor: Colors.white,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(15)),
                ),
                items: poliklinikler.map((brans) {
                  return DropdownMenuItem<String>(
                    value: brans,
                    child: Text(brans),
                  );
                }).toList(),
                onChanged: _poliklinikDegisti,
              ),
              
              const SizedBox(height: 20),

              // ================= 2. DROPDOWN: DOKTOR SEÇİMİ =================
              DropdownButtonFormField<Map<String, dynamic>>(
                isExpanded: true,
                value: secilenDoktor,
                // Eğer poliklinik seçilmediyse bu dropdown'ı kilitliyoruz (hint yazısı değişiyor)
                hint: Text(secilenPoliklinik == null 
                    ? "Önce poliklinik seçmelisiniz" 
                    : "Bu poliklinikten bir doktor seçin"),
                decoration: InputDecoration(
                  labelText: "Doktor Listesi",
                  filled: true,
                  fillColor: Colors.white,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(15)),
                ),
                // Poliklinik seçilmediyse tıklanamasın (`onChanged: null` kilitler)
                items: secilenPoliklinik == null 
                    ? null 
                    : filtrelenmisDoktorlar.map((doktor) {
                        return DropdownMenuItem<Map<String, dynamic>>(
                          value: doktor,
                          child: Text(
                            doktor['ad'], 
                            overflow: TextOverflow.ellipsis
                          ),
                        );
                      }).toList(),
                onChanged: secilenPoliklinik == null 
                    ? null 
                    : (yeni) => setState(() => secilenDoktor = yeni),
              ),
            ],

            const Spacer(),
            
            // ================= İLERLEME BUTONU =================
            SizedBox(
              width: double.infinity,
              height: 55,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.teal, 
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                ),
                // Hem poliklinik hem de doktor seçilmediyse buton pasif (null) kalır
                onPressed: (secilenPoliklinik == null || secilenDoktor == null)
                    ? null
                    : () async {
                        showDialog(
                          context: context,
                          barrierDismissible: false,
                          builder: (context) => const Center(child: CircularProgressIndicator(color: Colors.teal)),
                        );

                        try {
                          final sorgu = await FirebaseFirestore.instance
                              .collection('randevular')
                              .where('hasta_id', isEqualTo: widget.hastaId)
                              .where('doktor_id', isEqualTo: secilenDoktor!['id'].toString())
                              .get();

                          if (context.mounted) Navigator.pop(context);

                          if (sorgu.docs.isNotEmpty) {
                            if (context.mounted) {
                              showDialog(
                                context: context,
                                builder: (context) => AlertDialog(
                                  title: const Text("Zaten Randevunuz Var"),
                                  content: Text("Doktor ${secilenDoktor!['ad']} ile halihazırda bir randevunuz bulunmaktadır. Lütfen başka bir doktor seçiniz."),
                                  actions: [
                                    TextButton(
                                      onPressed: () => Navigator.pop(context),
                                      child: const Text("Tamam"),
                                    )
                                  ],
                                ),
                              );
                            }
                          } else {
                            if (context.mounted) {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (context) => RandevuPage(
                                    sikayetMetni: widget.sikayetMetni,
                                    hastaAdSoyad: widget.hastaAdSoyad,
                                    hastaId: widget.hastaId,
                                    secilenDoktor: secilenDoktor!,
                                    yas: widget.yas,
                                    cinsiyet: widget.cinsiyet,
                                    aciliyet: widget.aciliyet,
                                    onerilenPoliklinik: widget.onerilenPoliklinik,
                                    alternatifPoliklinik: widget.alternatifPoliklinik,
                                    klinikGerekce: widget.klinikGerekce,
                                  ),
                                ),
                              );
                            }
                          }
                        } catch (e) {
                          if (context.mounted) Navigator.pop(context);
                          print("Kontrol hatası: $e");
                        }
                      },
                child: const Text("Tarih ve Saat Seç", style: TextStyle(fontSize: 16)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}