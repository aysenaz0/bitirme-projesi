import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'sikayet_page.dart';

class AnaMenuPage extends StatefulWidget {
  final String hastaAdSoyad;
  final String hastaId;

  const AnaMenuPage({super.key, required this.hastaAdSoyad, required this.hastaId});

  @override
  State<AnaMenuPage> createState() => _AnaMenuPageState();
}

class _AnaMenuPageState extends State<AnaMenuPage> {
  // Tarihi kullanıcıya şık göstermek için (YYYY-MM-DD -> DD.MM.YYYY)
  String _formatTarih(String sqlTarih) {
    try {
      List<String> parcalar = sqlTarih.split('-');
      if (parcalar.length == 3) {
        return "${parcalar[2]}.${parcalar[1]}.${parcalar[0]}";
      }
    } catch (e) {
      print("Tarih formatlama hatası: $e");
    }
    return sqlTarih;
  }

  // --- MERKEZİ FONKSİYON: RANDEVU SORGULAMA VE LİSTELEME ---
  Future<void> randevuSorgula(BuildContext context, {bool iptalModu = false}) async {
    try {
      // İşlem başlarken yükleme göstergesi açalım
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) => const Center(child: CircularProgressIndicator(color: Colors.teal)),
      );

      // 1. Bugünün tarihini karşılaştırma formatında alıyoruz (Örn: 2026-05-13)
      DateTime simdi = DateTime.now();
String bugunFormati = "${simdi.day.toString().padLeft(2, '0')}.${simdi.month.toString().padLeft(2, '0')}.${simdi.year}";

      // 2. Sorgu: Sadece bu hastaya ait ve tarihi bugünden küçük OLMAYAN randevular
      final sorgu = await FirebaseFirestore.instance
          .collection('randevular')
          .where('hasta_id', isEqualTo: widget.hastaId)
          .where('tarih', isGreaterThanOrEqualTo: bugunFormati)
          .get();

      if (context.mounted) Navigator.pop(context);
      if (sorgu.docs.isNotEmpty) {
        // Randevuları tarihe göre sıralıyoruz (En yakın olan en üstte)
        var docs = sorgu.docs;
        docs.sort((a, b) => a['tarih'].toString().compareTo(b['tarih'].toString()));

        String tumRandevularMesaji = "";
        for (var i = 0; i < docs.length; i++) {
          var r = docs[i].data();
          String duzgunTarih = _formatTarih(r['tarih'] ?? "");
          
          tumRandevularMesaji += "${i + 1}. Randevu:\n"
              "👨‍⚕️ Doktor: ${r['doktor_ad']} (${r['brans']})\n"
              "📅 Tarih: $duzgunTarih\n"
              "⏰ Saat: ${r['saat']}\n"
              "--------------------------\n";
        }

        if (iptalModu) {
          _randevuIptalOnayDialog(context, docs.first.id, tumRandevularMesaji);
        } else {        
          _bilgiDialog(context, "Aktif Randevularınız", tumRandevularMesaji, Colors.teal);
        }
      } else {
        _bilgiDialog(
          context, 
          "Bilgi", 
          "Şu an için planlanmış bir randevunuz bulunmamaktadır. Yeni bir randevu almak için 'Randevu Al' butonunu kullanabilirsiniz.", 
          Colors.orange
        );
      }
    } catch (e) {
      if (context.mounted) Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Hata oluştu: $e"), backgroundColor: Colors.red),
      );
    }
  }

  // Randevu İptal Etme (Firebase Belge Silme)
  Future<void> randevuIptalEt(BuildContext context, String randevuDocId) async {
    try {
      await FirebaseFirestore.instance.collection('randevular').doc(randevuDocId).delete();
      if (context.mounted) Navigator.pop(context); 
      _bilgiDialog(context, "Başarılı", "Randevunuz başarıyla iptal edilmiştir.", Colors.green);
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("İptal işlemi başarısız!"), backgroundColor: Colors.red)
      );
    }
  }

  // --- TASARIM BİLEŞENLERİ (DİALOGLAR VE BUTONLAR) ---

  void _bilgiDialog(BuildContext context, String baslik, String icerik, Color renk) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(baslik, style: TextStyle(color: renk, fontWeight: FontWeight.bold)),
        content: SingleChildScrollView(child: Text(icerik)), 
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text("Tamam")),
        ],
      ),
    );
  }

  void _randevuIptalOnayDialog(BuildContext context, String randevuId, String randevuBilgisi) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text("Randevu İptali", style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold)),
        content: Text("$randevuBilgisi\nBu randevuyu (veya en yakın randevunuzu) iptal etmek istediğinize emin misiniz?"),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text("Vazgeç")),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red, foregroundColor: Colors.white),
            onPressed: () => randevuIptalEt(context, randevuId),
            child: const Text("Evet, İptal Et"),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Ana Menü"),
        backgroundColor: Colors.teal.shade100,
        centerTitle: true,
      ),
      body: Container(
        width: double.infinity,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Colors.teal.shade50, Colors.white],
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 30),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.local_hospital, size: 80, color: Colors.teal),
              const SizedBox(height: 20),
              Text(
                "Hoş geldiniz,\n${widget.hastaAdSoyad}",
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Colors.teal),
              ),
              const SizedBox(height: 50),
              _menuButonu(
                context: context,
                baslik: "Randevu Al",
                ikon: Icons.add_circle_outline,
                renk: Colors.teal,
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => SikayetPage(
                        hastaAdSoyad: widget.hastaAdSoyad,
                        hastaId: widget.hastaId,
                      ),
                    ),
                  );
                },
              ),
              const SizedBox(height: 20),
              _menuButonu(
                context: context,
                baslik: "Randevu Kontrol Et",
                ikon: Icons.event_note,
                renk: Colors.blue.shade700,
                onTap: () => randevuSorgula(context, iptalModu: false),
              ),
              const SizedBox(height: 20),
              _menuButonu(
                context: context,
                baslik: "Randevuyu İptal Et",
                ikon: Icons.event_busy,
                renk: Colors.red.shade600,
                onTap: () => randevuSorgula(context, iptalModu: true),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _menuButonu({
    required BuildContext context,
    required String baslik,
    required IconData ikon,
    required Color renk,
    required VoidCallback onTap,
  }) {
    return SizedBox(
      width: double.infinity,
      height: 65,
      child: ElevatedButton.icon(
        icon: Icon(ikon, size: 28),
        label: Text(baslik, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
        style: ElevatedButton.styleFrom(
          backgroundColor: renk,
          foregroundColor: Colors.white,
          elevation: 4,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
        ),
        onPressed: onTap,
      ),
    );
  }
}