import 'package:flutter/material.dart';
import 'oneri_page.dart';

class SikayetPage extends StatefulWidget {
  final String hastaAdSoyad;
  final String hastaId;

  const SikayetPage({
    super.key,
    required this.hastaAdSoyad,
    required this.hastaId,
  });

  @override
  State<SikayetPage> createState() => _SikayetPageState();
}

class _SikayetPageState extends State<SikayetPage> {
  final TextEditingController _sikayetController = TextEditingController();
  String sikayetMetni = "";

  int? secilenDogumYili;
  String? secilenCinsiyet; // 'Erkek' veya 'Kadın'

  final List<int> dogumYillari = List.generate(
    DateTime.now().year - 1929,
    (index) => DateTime.now().year - index,
  );

  @override
  void dispose() {
    _sikayetController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Şikayet ve Profil Bilgisi"),
        backgroundColor: Colors.teal.shade50,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 1. BÖLÜM: SERBEST METİN ŞİKAYET GİRİŞİ
            const Text(
              "1. Şikayetinizi Detaylıca Yazın",
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Colors.teal),
            ),
            const SizedBox(height: 5),
            const Text(
              "Belirtilerinizi, ne zamandır devam ettiğini ve şiddetini doğal cümlelerle açıklayın.",
              style: TextStyle(color: Colors.grey, fontSize: 12),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _sikayetController,
              maxLines: 4,
              maxLength: 300,
              onChanged: (val) {
                setState(() {
                  sikayetMetni = val.trim();
                });
              },
              decoration: InputDecoration(
                hintText: "Örn: Son 3 gündür şiddetli karın ağrım, yüksek ateşim ve bulantım var...",
                hintStyle: TextStyle(color: Colors.grey.shade400, fontSize: 13),
                filled: true,
                fillColor: Colors.teal.shade50.withOpacity(0.25),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(15)),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(15),
                  borderSide: const BorderSide(color: Colors.teal),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(15),
                  borderSide: const BorderSide(color: Colors.teal, width: 2),
                ),
              ),
            ),

            const Divider(height: 30, thickness: 1.2),

            // 2. BÖLÜM: YAŞ VE CİNSİYET SEÇİMİ
            const Text(
              "2. Hasta Yaş ve Cinsiyet Bilgisi",
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Colors.teal),
            ),
            const SizedBox(height: 5),
            const Text(
              "Doğru aciliyet analizi yapılabilmesi için gereklidir.",
              style: TextStyle(color: Colors.grey, fontSize: 12),
            ),
            const SizedBox(height: 15),

            Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<int>(
                    value: secilenDogumYili,
                    hint: const Text("Doğum Yılı"),
                    decoration: InputDecoration(
                      prefixIcon: const Icon(Icons.cake, color: Colors.teal),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(15)),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
                    ),
                    items: dogumYillari.map((yil) {
                      return DropdownMenuItem<int>(
                        value: yil,
                        child: Text(yil.toString()),
                      );
                    }).toList(),
                    onChanged: (yeniYil) => setState(() => secilenDogumYili = yeniYil),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: DropdownButtonFormField<String>(
                    value: secilenCinsiyet,
                    hint: const Text("Cinsiyet"),
                    decoration: InputDecoration(
                      prefixIcon: const Icon(Icons.wc, color: Colors.teal),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(15)),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
                    ),
                    items: const [
                      DropdownMenuItem(value: "Erkek", child: Text("Erkek")),
                      DropdownMenuItem(value: "Kadın", child: Text("Kadın")),
                    ],
                    onChanged: (yeniCinsiyet) => setState(() => secilenCinsiyet = yeniCinsiyet),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 40),

            // İLERLEME BUTONU
            SizedBox(
              width: double.infinity,
              height: 55,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.teal,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                ),
                // En az 5 karakterlik anlamlı bir şikayet yazılmadan buton açılmaz
                onPressed: (sikayetMetni.length < 5 || secilenDogumYili == null || secilenCinsiyet == null)
                    ? null
                    : () {
                        int hesaplananYas = DateTime.now().year - secilenDogumYili!;
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => OneriPage(
                              sikayetMetni: sikayetMetni, // Tekil String olarak gönderiyoruz
                              hastaAdSoyad: widget.hastaAdSoyad,
                              hastaId: widget.hastaId,
                              yas: hesaplananYas,
                              cinsiyet: secilenCinsiyet!,
                            ),
                          ),
                        );
                      },
                child: const Text("Poliklinik Önerisi Al", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}