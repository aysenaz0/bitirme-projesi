import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'dart:convert';
import 'package:crypto/crypto.dart';
import 'ana_menu_page.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final tcController = TextEditingController();
  final adController = TextEditingController();
  final sifreController = TextEditingController();

  @override
  void dispose() {
    tcController.dispose();
    adController.dispose();
    sifreController.dispose();
    super.dispose();
  }

  // 🔐 Şifreyi SHA-256 ile maskeleyen fonksiyon
  String _sifreyiHashle(String sifre) {
    var bytes = utf8.encode(sifre);
    var digest = sha256.convert(bytes);
    return digest.toString();
  }

  Future<void> loginSorgula() async {
    String tc = tcController.text.trim();
    String adSoyad = adController.text.trim();
    String sifre = sifreController.text.trim();

    if (tc.isEmpty || sifre.isEmpty || adSoyad.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Lütfen tüm alanları doldurun!")),
      );
      return;
    }

    try {
      String hashliSifre = _sifreyiHashle(sifre);
      final sorgu = await FirebaseFirestore.instance
          .collection('hastalar')
          .where('tc_no', isEqualTo: tc)
          .where('sifre', isEqualTo: hashliSifre)
          .get();

      if (sorgu.docs.isNotEmpty) {
        var hastaVerisi = sorgu.docs.first;
        String gelenId = hastaVerisi.id;

        if (mounted) {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(
              builder: (context) => AnaMenuPage(
                hastaAdSoyad: adSoyad,
                hastaId: gelenId,
              ),
            ),
          );
        }
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text("Hatalı TC veya Şifre!"),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Firebase hatası: $e"), backgroundColor: Colors.orange),
        );
      }
    }
  }

  // 🔑 ŞİFREMİ UNUTTUM DİALOG PENCERESİ
  void _sifremiUnuttumDialog() {
    final resetTcController = TextEditingController();
    final resetTelController = TextEditingController();
    final yeniSifreController = TextEditingController();
    bool islemSuruyor = false;

    showDialog(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) {
          return AlertDialog(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            title: const Row(
              children: [
                Icon(Icons.lock_reset_rounded, color: Colors.teal, size: 28),
                SizedBox(width: 8),
                Text("Şifre Sıfırlama", style: TextStyle(color: Colors.teal, fontWeight: FontWeight.bold)),
              ],
            ),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    "Güvenlik doğrulaması için kayıtlı TC Kimlik ve Telefon numaranızı girerek yeni şifrenizi belirleyin.",
                    style: TextStyle(fontSize: 13, color: Colors.grey),
                  ),
                  const SizedBox(height: 15),
                  TextField(
                    controller: resetTcController,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      labelText: "TC Kimlik No",
                      prefixIcon: const Icon(Icons.badge_outlined),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: resetTelController,
                    keyboardType: TextInputType.phone,
                    decoration: InputDecoration(
                      labelText: "Kayıtlı Telefon (05XX...)",
                      prefixIcon: const Icon(Icons.phone_outlined),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: yeniSifreController,
                    obscureText: true,
                    decoration: InputDecoration(
                      labelText: "Yeni Şifre",
                      prefixIcon: const Icon(Icons.lock_outline),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: islemSuruyor ? null : () => Navigator.pop(dialogContext),
                child: const Text("Vazgeç", style: TextStyle(color: Colors.grey)),
              ),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.teal,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                ),
                onPressed: islemSuruyor
                    ? null
                    : () async {
                        String tc = resetTcController.text.trim();
                        String tel = resetTelController.text.trim();
                        String yeniSifre = yeniSifreController.text.trim();

                        if (tc.isEmpty || tel.isEmpty || yeniSifre.isEmpty) {
                          ScaffoldMessenger.of(this.context).showSnackBar(
                            const SnackBar(content: Text("Lütfen tüm alanları doldurun!"), backgroundColor: Colors.orange),
                          );
                          return;
                        }

                        setDialogState(() => islemSuruyor = true);

                        try {
                          // 1. Adım: hastalar koleksiyonunda bu TC var mı kontrol et
                          final hastaSorgu = await FirebaseFirestore.instance
                              .collection('hastalar')
                              .where('tc_no', isEqualTo: tc)
                              .get();

                          if (hastaSorgu.docs.isEmpty) {
                            setDialogState(() => islemSuruyor = false);
                            if (mounted) {
                              ScaffoldMessenger.of(this.context).showSnackBar(
                                const SnackBar(content: Text("Bu TC numarasına ait kayıt bulunamadı!"), backgroundColor: Colors.red),
                              );
                            }
                            return;
                          }

                          // 2. Adım: hastalar_iletisim koleksiyonunda TC ve Telefon eşleşiyor mu kontrol et
                          final iletisimSorgu = await FirebaseFirestore.instance
                              .collection('hastalar_iletisim')
                              .where('hasta_id', isEqualTo: tc)
                              .where('telefon', isEqualTo: tel)
                              .get();

                          if (iletisimSorgu.docs.isEmpty) {
                            setDialogState(() => islemSuruyor = false);
                            if (mounted) {
                              ScaffoldMessenger.of(this.context).showSnackBar(
                                const SnackBar(content: Text("TC ve Telefon numarası eşleşmiyor!"), backgroundColor: Colors.red),
                              );
                            }
                            return;
                          }

                          // 3. Adım: Eşleşme başarılı! Yeni şifreyi SHA-256 yapıp güncelle
                          String docId = hastaSorgu.docs.first.id;
                          String yeniHashliSifre = _sifreyiHashle(yeniSifre);

                          await FirebaseFirestore.instance
                              .collection('hastalar')
                              .doc(docId)
                              .update({'sifre': yeniHashliSifre});

                          if (dialogContext.mounted) Navigator.pop(dialogContext);
                          if (mounted) {
                            ScaffoldMessenger.of(this.context).showSnackBar(
                              const SnackBar(
                                content: Text("Şifreniz başarıyla güncellendi! Yeni şifrenizle giriş yapabilirsiniz."),
                                backgroundColor: Colors.green,
                              ),
                            );
                          }
                        } catch (e) {
                          setDialogState(() => islemSuruyor = false);
                          if (mounted) {
                            ScaffoldMessenger.of(this.context).showSnackBar(
                              SnackBar(content: Text("Hata oluştu: $e"), backgroundColor: Colors.red),
                            );
                          }
                        }
                      },
                child: islemSuruyor
                    ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                    : const Text("Şifreyi Güncelle"),
              ),
            ],
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(backgroundColor: Colors.teal.shade50, elevation: 0),
      body: Container(
        height: double.infinity,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Colors.teal.shade50, Colors.white],
          ),
        ),
        child: SingleChildScrollView(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 30),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.health_and_safety_rounded, size: 90, color: Colors.teal),
                const SizedBox(height: 10),
                const Text(
                  "Sistem Girişi",
                  style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.teal),
                ),
                const SizedBox(height: 40),
                _buildTextField(tcController, "TC Kimlik No", Icons.badge_outlined, false, TextInputType.number),
                const SizedBox(height: 15),
                _buildTextField(adController, "Ad Soyad", Icons.person_outline, false, TextInputType.name),
                const SizedBox(height: 15),
                _buildTextField(sifreController, "Şifre", Icons.lock_outline, true, TextInputType.text),
                
                // 🆕 ŞİFREMİ UNUTTUM BUTONU
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    onPressed: _sifremiUnuttumDialog,
                    child: const Text(
                      "Şifremi Unuttum?",
                      style: TextStyle(color: Colors.teal, fontWeight: FontWeight.bold),
                    ),
                  ),
                ),
                
                const SizedBox(height: 15),
                SizedBox(
                  width: double.infinity,
                  height: 55,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.teal,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                    ),
                    onPressed: loginSorgula,
                    child: const Text("Devam Et", style: TextStyle(fontSize: 18)),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTextField(
    TextEditingController controller,
    String label,
    IconData icon,
    bool isPassword,
    TextInputType keyboardType,
  ) {
    return TextField(
      controller: controller,
      obscureText: isPassword,
      keyboardType: keyboardType,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon),
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(15), borderSide: BorderSide.none),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(15),
          borderSide: BorderSide(color: Colors.teal.shade100),
        ),
      ),
    );
  }
}