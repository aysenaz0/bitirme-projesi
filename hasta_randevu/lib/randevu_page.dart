
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:url_launcher/url_launcher.dart';
import 'ozet_page.dart';

class RandevuPage extends StatefulWidget {
  final String sikayetMetni;
  final String hastaAdSoyad;
  final String hastaId;
  final Map<String, dynamic> secilenDoktor;
  final int yas;
  final String cinsiyet;
  final String aciliyet;
  final String onerilenPoliklinik;
  final String? alternatifPoliklinik;
  final String klinikGerekce;

  const RandevuPage({
    super.key,
    required this.sikayetMetni,
    required this.hastaAdSoyad,
    required this.hastaId,
    required this.secilenDoktor,
    required this.yas,
    required this.cinsiyet,
    required this.aciliyet,
    this.onerilenPoliklinik = "",
    this.alternatifPoliklinik,
    this.klinikGerekce = "",
  });

  @override
  State<RandevuPage> createState() => _RandevuPageState();
}

class _RandevuPageState extends State<RandevuPage> {
  DateTime? secilenGun;

  late String _gizliAciliyet;

  // GEMİNİ KLİNİK ÖNERİSİ İÇİN EKLENEN DEĞİŞKENLER
  late String _onerilenPoliklinik;
  String? _alternatifPoliklinik;
  late String _klinikGerekce;

  List<Map<String, dynamic>> musaitSaatler = [];
  Map<String, List<Map<String, dynamic>>> gruplanmisSaatler = {};

  bool yukleniyor = false;
  bool aciliyetYukleniyor = false;

  @override
  void initState() {
    super.initState();
    _gizliAciliyet = widget.aciliyet;
    _onerilenPoliklinik = widget.onerilenPoliklinik;
    _alternatifPoliklinik = widget.alternatifPoliklinik;
    _klinikGerekce = widget.klinikGerekce;
  }

  DateTime uygunBaslangicTarihi() {
    DateTime now = DateTime.now();

    while (now.weekday == DateTime.saturday ||
        now.weekday == DateTime.sunday) {
      now = now.add(const Duration(days: 1));
    }

    return now;
  }

  Future<void> _smsUygulamasiniAc(
    String telefonNo,
    String mesaj,
  ) async {
    String temizTelefon = telefonNo.replaceAll(' ', '').trim();

    final Uri smsUri = Uri(
      scheme: 'sms',
      path: temizTelefon,
      queryParameters: <String, String>{
        'body': mesaj,
      },
    );

    try {
      if (await canLaunchUrl(smsUri)) {
        await launchUrl(smsUri);
      } else {
        await launchUrl(
          smsUri,
          mode: LaunchMode.externalApplication,
        );
      }
    } catch (e) {
      print("SMS açma hatası: $e");
    }
  }

  Future<void> saatleriGetir() async {
    if (secilenGun == null || aciliyetYukleniyor) return;

    setState(() => yukleniyor = true);

    try {
      String tarihSorgu =
          "${secilenGun!.day.toString().padLeft(2, '0')}."
          "${secilenGun!.month.toString().padLeft(2, '0')}."
          "${secilenGun!.year}";

      final alinanRandevularSorgu =
          await FirebaseFirestore.instance
              .collection('randevular')
              .where(
                'doktor_id',
                isEqualTo: widget.secilenDoktor['id'].toString(),
              )
              .where(
                'tarih',
                isEqualTo: tarihSorgu,
              )
              .get();

      List<String> doluSaatler =
          alinanRandevularSorgu.docs
              .map((doc) => doc['saat'].toString())
              .toList();

      List<String> sorgulanacakTipler = [];

      if (_gizliAciliyet == "COK_ACIL") {
        sorgulanacakTipler = [
          "COK_ACIL",
          "ACIL",
          "NORMAL",
        ];
      } else if (_gizliAciliyet == "ACIL") {
        sorgulanacakTipler = [
          "ACIL",
          "NORMAL",
        ];
      } else {
        sorgulanacakTipler = ["NORMAL"];
      }

      final sablonSorgu =
          await FirebaseFirestore.instance
              .collection('saat_sablonlari')
              .where(
                'aciliyet_tipi',
                whereIn: sorgulanacakTipler,
              )
              .get();

      DateTime suAn = DateTime.now();

      List<Map<String, dynamic>> geciciSaatler =
          sablonSorgu.docs.where((doc) {
        String hamSaat = doc['saat'];

        if (doluSaatler.contains(hamSaat)) {
          return false;
        }

        if (secilenGun!.year == suAn.year &&
            secilenGun!.month == suAn.month &&
            secilenGun!.day == suAn.day) {
          int hSaat = int.parse(hamSaat.split(':')[0]);
          int hDakika = int.parse(hamSaat.split(':')[1]);

          if (hSaat < suAn.hour) return false;

          if (hSaat == suAn.hour &&
              hDakika <= suAn.minute) {
            return false;
          }
        }

        return true;
      }).map((doc) {
        return <String, dynamic>{
          'saat': doc['saat'],
          'saat_formatli':
              doc['saat'].toString().substring(0, 5),
          'aciliyet_tipi': doc['aciliyet_tipi'],
        };
      }).toList();

      if (geciciSaatler.isEmpty &&
          (_gizliAciliyet == "COK_ACIL" ||
              _gizliAciliyet == "ACIL")) {
        await _normalHastayiKaydirVeAcilAlanAc(
          alinanRandevularSorgu.docs,
          tarihSorgu,
        );
        return;
      }

      if (!mounted) return;

      setState(() {
        musaitSaatler = geciciSaatler;

        musaitSaatler.sort(
          (a, b) => a['saat'].compareTo(b['saat']),
        );

        gruplanmisSaatler.clear();

        for (var saatHaritasi in musaitSaatler) {
          String hamSaat = saatHaritasi['saat_formatli'];

          String anaSaatGrubu =
              "${hamSaat.split(':')[0]}:00";

          if (!gruplanmisSaatler.containsKey(anaSaatGrubu)) {
            gruplanmisSaatler[anaSaatGrubu] = [];
          }

          gruplanmisSaatler[anaSaatGrubu]!.add(saatHaritasi);
        }

        yukleniyor = false;
      });
    } catch (e) {
      print("Firebase Saat Hatası: $e");

      if (mounted) {
        setState(() => yukleniyor = false);
      }
    }
  }

  Future<void> _normalHastayiKaydirVeAcilAlanAc(
    List<QueryDocumentSnapshot> oGununRandevulari,
    String tarihSorgu,
  ) async {
    try {
      var normalRandevular =
          oGununRandevulari
              .where((doc) => doc['aciliyet'] == 'NORMAL')
              .toList();

      if (normalRandevular.isNotEmpty) {
        normalRandevular.sort(
          (a, b) => a['saat']
              .toString()
              .compareTo(b['saat'].toString()),
        );

        var ertelenecekDoc = normalRandevular.first;

        String ertelenecekHastaId =
            ertelenecekDoc['hasta_id'];

        String ertelenecekHastaAdSoyad =
            ertelenecekDoc['hasta_ad'];

        String bosaltilanSaat =
            ertelenecekDoc['saat'];

        final iletisimSorgu =
            await FirebaseFirestore.instance
                .collection('hastalar_iletisim')
                .where(
                  'hasta_id',
                  isEqualTo: ertelenecekHastaId,
                )
                .get();

        String telefon = "";

        if (iletisimSorgu.docs.isNotEmpty) {
          telefon =
              iletisimSorgu.docs.first['telefon'] ?? "";
        }

        String smsMesaji =
            "Sayin hastamiz $ertelenecekHastaAdSoyad, "
            "acil vaka nedeniyle $tarihSorgu "
            "$bosaltilanSaat randevunuz ertelenmistir. "
            "Lutfen sistemden yeni tarih seciniz.";

        await FirebaseFirestore.instance
            .collection('randevular')
            .doc(ertelenecekDoc.id)
            .delete();

        if (telefon.isNotEmpty) {
          _smsUygulamasiniAc(telefon, smsMesaji);
        }

        if (mounted) {
          showDialog(
            context: context,
            barrierDismissible: false,
            builder: (context) => AlertDialog(
              title: const Text(
                "Öncelikli Randevu Ataması",
                style: TextStyle(
                  color: Colors.red,
                  fontWeight: FontWeight.bold,
                ),
              ),
              content: Text(
                "Öncelikli değerlendirme durumunuz nedeniyle, "
                "seçtiğiniz tarihteki saat $bosaltilanSaat "
                "randevusu size ayrılmıştır.\n\n"
                "'Anladım, Randevuyu Seç' butonuna tıklayarak "
                "randevunuzu onaylamanız gerekmektedir.",
              ),
              actions: [
                TextButton(
                  onPressed: () {
                    Navigator.pop(context);
                    saatleriGetir();
                  },
                  child: const Text(
                    "Anladım, Randevuyu Seç",
                  ),
                ),
              ],
            ),
          );
        }
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                "Bu gün tüm acil kontenjanları doludur. "
                "Lütfen başka bir gün seçiniz.",
              ),
              backgroundColor: Colors.orange,
            ),
          );
        }
      }
    } catch (e) {
      print("Erteleme hatası: $e");
    } finally {
      if (mounted) {
        setState(() => yukleniyor = false);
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
    List<String> siraliAnaSaatler =
        gruplanmisSaatler.keys.toList()..sort();

    return Scaffold(
      appBar: AppBar(
        title: const Text("Tarih ve Saat Seçimi"),
      ),
      body: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            color: Colors.teal.withOpacity(0.1),
            child: Row(
              children: [
                const Icon(
                  Icons.person,
                  color: Colors.teal,
                ),
                const SizedBox(width: 10),
                Text(
                  "Doktor: ${widget.secilenDoktor['ad']}",
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),

          if (!aciliyetYukleniyor) ...[
            _buildAciliyetBilgiKart(),
            _buildPoliklinikOneriKart(),
          ],

          ListTile(
            leading: const Icon(
              Icons.calendar_month,
              color: Colors.teal,
            ),
            title: Text(
              secilenGun == null
                  ? "Lütfen Tarih Seçin"
                  : "${secilenGun!.day.toString().padLeft(2, '0')}."
                    "${secilenGun!.month.toString().padLeft(2, '0')}."
                    "${secilenGun!.year}",
            ),
            trailing: const Icon(
              Icons.arrow_forward_ios,
              size: 16,
            ),
            onTap: aciliyetYukleniyor
                ? null
                : () async {
                    final DateTime? date =
                        await showDatePicker(
                      context: context,
                      initialDate: uygunBaslangicTarihi(),
                      firstDate: DateTime.now(),
                      lastDate: DateTime.now().add(
                        const Duration(days: 365),
                      ),
                      locale: const Locale('tr', 'TR'),
                      selectableDayPredicate:
                          (DateTime day) {
                        return day.weekday !=
                                DateTime.saturday &&
                            day.weekday !=
                                DateTime.sunday;
                      },
                    );

                    if (date != null) {
                      setState(() {
                        secilenGun = date;
                      });

                      saatleriGetir();
                    }
                  },
          ),

          const Divider(height: 1),

          if (aciliyetYukleniyor || yukleniyor)
            const Expanded(
              child: Center(
                child: CircularProgressIndicator(
                  color: Colors.teal,
                ),
              ),
            )
          else if (secilenGun != null &&
              musaitSaatler.isEmpty)
            const Expanded(
              child: Center(
                child: Text(
                  "Bu gün için uygun randevu saati bulunamadı.",
                ),
              ),
            )
          else if (secilenGun != null) ...[
            Expanded(
              child: ListView.builder(
                padding: const EdgeInsets.symmetric(
                  horizontal: 15,
                  vertical: 5,
                ),
                itemCount: siraliAnaSaatler.length,
                itemBuilder: (context, index) {
                  String anaSaat =
                      siraliAnaSaatler[index];

                  List<Map<String, dynamic>> altDakikalar =
                      gruplanmisSaatler[anaSaat]!;

                  return Card(
                    margin: const EdgeInsets.only(
                      bottom: 10,
                    ),
                    elevation: 2,
                    shape: RoundedRectangleBorder(
                      borderRadius:
                          BorderRadius.circular(12),
                    ),
                    child: ExpansionTile(
                      leading: const Icon(
                        Icons.access_time,
                        color: Colors.teal,
                      ),
                      title: Text(
                        anaSaat,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                      subtitle: Text(
                        "${altDakikalar.length} adet uygun randevu var",
                        style: TextStyle(
                          color: Colors.grey.shade600,
                          fontSize: 12,
                        ),
                      ),
                      children: [
                        Padding(
                          padding:
                              const EdgeInsets.all(12),
                          child: GridView.builder(
                            shrinkWrap: true,
                            physics:
                                const NeverScrollableScrollPhysics(),
                            gridDelegate:
                                const SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: 3,
                              childAspectRatio: 2.2,
                              mainAxisSpacing: 8,
                              crossAxisSpacing: 8,
                            ),
                            itemCount: altDakikalar.length,
                            itemBuilder:
                                (context, altIndex) {
                              var tekSaat =
                                  altDakikalar[altIndex];

                              return ElevatedButton(
                                style:
                                    ElevatedButton.styleFrom(
                                  backgroundColor:
                                      Colors.teal.shade50,
                                  foregroundColor:
                                      Colors.teal.shade900,
                                  elevation: 0,
                                  shape:
                                      RoundedRectangleBorder(
                                    borderRadius:
                                        BorderRadius.circular(8),
                                  ),
                                ),
                                onPressed: () {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (context) =>
                                          OzetPage(
                                        hastaId:
                                            widget.hastaId,
                                        hastaAd:
                                            widget.hastaAdSoyad,
                                        doktorId:
                                            widget.secilenDoktor['id']
                                                .toString(),
                                        doktorAd:
                                            widget.secilenDoktor['ad'],
                                        brans:
                                            widget.secilenDoktor['brans'],
                                        sikayetler: [
                                          widget.sikayetMetni
                                        ],
                                        tarih:
                                            "${secilenGun!.day.toString().padLeft(2, '0')}."
                                            "${secilenGun!.month.toString().padLeft(2, '0')}."
                                            "${secilenGun!.year}",
                                        saat: tekSaat['saat'],
                                        aciliyet:
                                            _gizliAciliyet,
                                      ),
                                    ),
                                  );
                                },
                                child: Text(
                                  tekSaat['saat_formatli'],
                                  style:
                                      const TextStyle(
                                    fontWeight:
                                        FontWeight.bold,
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ],
        ],
      ),
    );
  }
}
