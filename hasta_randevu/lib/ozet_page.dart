import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class OzetPage extends StatelessWidget {
  final String hastaId, hastaAd, doktorId, doktorAd, brans, tarih, saat, aciliyet;
  final List<String> sikayetler;

  const OzetPage({
    super.key,
    required this.hastaId,
    required this.hastaAd,
    required this.doktorId,
    required this.doktorAd,
    required this.brans,
    required this.tarih,
    required this.saat,
    required this.aciliyet,
    required this.sikayetler,
  });

  // Firebase'e randevu kaydetme fonksiyonu
  Future<void> randevuKaydet(BuildContext context) async {
    try {
      await FirebaseFirestore.instance.collection('randevular').add({
        "hasta_id": hastaId,
        "hasta_ad": hastaAd,
        "doktor_id": doktorId,
        "doktor_ad": doktorAd,
        "brans": brans,
        "tarih": tarih,
        "saat": saat,
        "aciliyet": aciliyet,
        "sikayetler": sikayetler,
        "kayit_tarihi": FieldValue.serverTimestamp(),
      });

      if (context.mounted) {
        Navigator.of(context).popUntil((route) => route.isFirst);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("Randevunuz Başarıyla Onaylandı!"),
            backgroundColor: Colors.teal,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } catch (e) {
      print("Kayıt hatası: $e");
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Hata oluştu: $e"), backgroundColor: Colors.red),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    String formatliSaat = saat.length >= 5 ? saat.substring(0, 5) : saat;
    String sikayetMetni = sikayetler.join(", ");

    return Scaffold(
      appBar: AppBar(
        title: const Text("Randevu Özeti"),
        backgroundColor: Colors.teal.shade100,
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            const Icon(Icons.check_circle_outline, size: 100, color: Colors.teal),
            const SizedBox(height: 20),
            Text(
              "Sayın $hastaAd,",
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),
            const Text(
              "Seçtiğiniz randevu bilgileri aşağıdadır. Lütfen kontrol edip onaylayınız.",
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 15, color: Colors.grey),
            ),
            const Divider(height: 40, thickness: 1),

            Container(
              padding: const EdgeInsets.all(15),
              decoration: BoxDecoration(
                color: Colors.teal.withOpacity(0.05),
                borderRadius: BorderRadius.circular(15),
                border: Border.all(color: Colors.teal.shade100),
              ),
              child: Column(
                children: [
                  _ozetSatir(Icons.person, "Doktor", "$doktorAd ($brans)"),
                  const SizedBox(height: 12),
                  _ozetSatir(Icons.calendar_today, "Tarih", tarih),
                  const SizedBox(height: 12),
                  _ozetSatir(Icons.access_time, "Saat", formatliSaat),
                  if (sikayetMetni.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    _ozetSatir(Icons.notes_rounded, "Şikayet", sikayetMetni),
                  ],
                ],
              ),
            ),

            const Spacer(),

            SizedBox(
              width: double.infinity,
              height: 60,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.teal,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                  elevation: 5,
                ),
                onPressed: () => randevuKaydet(context),
                child: const Text(
                  "RANDEVUYU ONAYLA",
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
              ),
            ),
            const SizedBox(height: 10),
          ],
        ),
      ),
    );
  }

  Widget _ozetSatir(IconData ikon, String baslik, String icerik) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(ikon, color: Colors.teal, size: 20),
        const SizedBox(width: 10),
        Text("$baslik:", style: const TextStyle(fontWeight: FontWeight.w600)),
        const SizedBox(width: 5),
        Expanded(child: Text(icerik, style: const TextStyle(color: Colors.black87))),
      ],
    );
  }
}