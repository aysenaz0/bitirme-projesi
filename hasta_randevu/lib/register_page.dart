import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'dart:convert';
import 'package:crypto/crypto.dart';

class RegisterPage extends StatefulWidget {
  const RegisterPage({super.key});

  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
  final tcController = TextEditingController();
  final adController = TextEditingController();
  final sifreController = TextEditingController();
  final telController = TextEditingController(); // 🆕 Telefon Controller

  String _sifreyiHashle(String sifre) {
    var bytes = utf8.encode(sifre);
    var digest = sha256.convert(bytes);
    return digest.toString();
  }

  Future<void> kayitOl() async {
    String tc = tcController.text.trim();
    String adSoyad = adController.text.trim();
    String sifre = sifreController.text.trim();
    String tel = telController.text.trim(); // 🆕 Telefon

    if (tc.isEmpty || adSoyad.isEmpty || sifre.isEmpty || tel.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Lütfen tüm alanları doldurun!"), backgroundColor: Colors.orange)
      );
      return;
    }

    try {
      final kontrol = await FirebaseFirestore.instance
          .collection('hastalar')
          .where('tc_no', isEqualTo: tc)
          .get();

      if (kontrol.docs.isNotEmpty) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text("Bu TC Kimlik numarası zaten kayıtlı!"), backgroundColor: Colors.red)
          );
        }
        return;
      }

      String guvenliSifre = _sifreyiHashle(sifre);

      // 1. Hastayı 'hastalar' koleksiyonuna ekliyoruz
      await FirebaseFirestore.instance.collection('hastalar').add({
        'tc_no': tc,
        'ad_soyad': adSoyad,
        'sifre': guvenliSifre, 
        'olusturulma_tarihi': FieldValue.serverTimestamp(),
      });
      await FirebaseFirestore.instance.collection('hastalar_iletisim').add({
        'hasta_id': tc,
        'ad_soyad': adSoyad,
        'telefon': tel,
        'kayit_tarihi': FieldValue.serverTimestamp(),
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Hesabınız başarıyla oluşturuldu! Giriş yapabilirsiniz."), backgroundColor: Colors.green)
        );
        Navigator.pop(context); 
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Kayıt hatası: $e"), backgroundColor: Colors.red)
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(backgroundColor: Colors.teal.shade50, elevation: 0),
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Colors.teal.shade50, Colors.white],
          ),
        ),
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 30),
            child: Column(
              children: [
                const Icon(Icons.person_add_alt_1_rounded, size: 80, color: Colors.teal),
                const SizedBox(height: 10),
                const Text("Yeni Hesap Oluştur", style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Colors.teal)),
                const SizedBox(height: 30),
                _buildTextField(tcController, "TC Kimlik No", Icons.badge_outlined, false, TextInputType.number),
                const SizedBox(height: 12),
                _buildTextField(adController, "Ad Soyad", Icons.person_outline, false, TextInputType.name),
                const SizedBox(height: 12),
                // 🆕 TELEFON NUMARASI ALANI
                _buildTextField(telController, "Telefon Numarası (05XX...)", Icons.phone_outlined, false, TextInputType.phone),
                const SizedBox(height: 12),
                _buildTextField(sifreController, "Şifre Belirleyin", Icons.lock_outline, true, TextInputType.text),
                const SizedBox(height: 30),
                SizedBox(
                  width: double.infinity,
                  height: 55,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.teal,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                    ),
                    onPressed: kayitOl,
                    child: const Text("Kayıt Ol ve Tamamla", style: TextStyle(fontSize: 18)),
                  ),
                ),
                const SizedBox(height: 20),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTextField(TextEditingController controller, String label, IconData icon, bool isPassword, TextInputType keyboardType) {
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
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(15), borderSide: BorderSide(color: Colors.teal.shade100)),
      ),
    );
  }
}