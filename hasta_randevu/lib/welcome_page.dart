import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'login_page.dart';
import 'register_page.dart';
import 'ana_menu_page.dart';

class WelcomePage extends StatelessWidget {
  const WelcomePage({super.key});

  void _misafirBilgiAlDialog(BuildContext context) {
    final misafirAdController = TextEditingController();
    final misafirTcController = TextEditingController();
    final misafirTelController = TextEditingController(); // 🆕 Telefon Controller

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text(
          "Misafir Bilgileri", 
          style: TextStyle(color: Colors.teal, fontWeight: FontWeight.bold),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              "Randevunuzu sonradan kontrol edebilmeniz için bilgilerinizi giriniz.", 
              style: TextStyle(fontSize: 13, color: Colors.grey),
            ),
            const SizedBox(height: 15),
            TextField(
              controller: misafirAdController,
              decoration: InputDecoration(
                labelText: "Ad Soyad",
                prefixIcon: const Icon(Icons.person_outline),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: misafirTcController,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                labelText: "TC Kimlik No",
                prefixIcon: const Icon(Icons.badge_outlined),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
            const SizedBox(height: 12),
            // 🆕 TELEFON NUMARASI ALANI
            TextField(
              controller: misafirTelController,
              keyboardType: TextInputType.phone,
              decoration: InputDecoration(
                labelText: "Telefon Numarası (05XX...)",
                prefixIcon: const Icon(Icons.phone_outlined),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("Vazgeç", style: TextStyle(color: Colors.grey)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.teal, 
              foregroundColor: Colors.white,
            ),
            onPressed: () async {
              if (misafirAdController.text.isNotEmpty && 
                  misafirTcController.text.isNotEmpty && 
                  misafirTelController.text.isNotEmpty) {
                
                String ad = misafirAdController.text.trim();
                String tc = misafirTcController.text.trim();
                String tel = misafirTelController.text.trim();
                
                // 💾 hastalar_iletisim tablosuna misafir telefonunu kaydediyoruz
                await FirebaseFirestore.instance.collection('hastalar_iletisim').add({
                  'hasta_id': tc,
                  'ad_soyad': ad,
                  'telefon': tel,
                  'kayit_tarihi': FieldValue.serverTimestamp(),
                });

                if (context.mounted) {
                  Navigator.pop(context);
                  Navigator.pushReplacement(
                    context,
                    MaterialPageRoute(
                      builder: (context) => AnaMenuPage(
                        hastaAdSoyad: "$ad (Misafir)",
                        hastaId: tc, 
                      ),
                    ),
                  );
                }
              } else {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text("Lütfen tüm alanları doldurun!"))
                );
              }
            },
            child: const Text("Giriş Yap"),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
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
              const Icon(Icons.local_hospital_rounded, size: 100, color: Colors.teal),
              const SizedBox(height: 15),
              const Text(
                "Akıllı Randevu Sistemi",
                style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold, color: Colors.teal),
              ),
              const SizedBox(height: 8),
              Text(
                "Yapay zeka destekli önceliklendirme otomasyonu",
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 14, color: Colors.teal.shade700, fontStyle: FontStyle.italic),
              ),
              const SizedBox(height: 60),

              _welcomeButonu(
                baslik: "Giriş Yap",
                ikon: Icons.login_rounded,
                renk: Colors.teal,
                onPressed: () {
                  Navigator.push(context, MaterialPageRoute(builder: (context) => const LoginPage()));
                },
              ),
              const SizedBox(height: 15),

              _welcomeButonu(
                baslik: "Hesap Oluştur (Kayıt Ol)",
                ikon: Icons.person_add_alt_1_rounded,
                renk: Colors.teal.shade700,
                onPressed: () {
                  Navigator.push(context, MaterialPageRoute(builder: (context) => const RegisterPage()));
                },
              ),
              const SizedBox(height: 15),

              _welcomeButonu(
                baslik: "Üye Olmadan Devam Et",
                ikon: Icons.arrow_forward_rounded,
                renk: Colors.grey.shade700,
                onPressed: () => _misafirBilgiAlDialog(context),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _welcomeButonu({
    required String baslik, 
    required IconData ikon, 
    required Color renk, 
    required VoidCallback onPressed
  }) {
    return SizedBox(
      width: double.infinity,
      height: 60,
      child: ElevatedButton.icon(
        icon: Icon(ikon, size: 24),
        label: Text(baslik, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
        style: ElevatedButton.styleFrom(
          backgroundColor: renk,
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
          elevation: 2,
        ),
        onPressed: onPressed,
      ),
    );
  }
}