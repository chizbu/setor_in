import 'dart:convert';
import 'dart:typed_data';

import 'package:shared_preferences/shared_preferences.dart';

class UserData {
  static final UserData _instance = UserData._internal();

  factory UserData() => _instance;

  UserData._internal();

  String nama = '';
  String email = '';
  String noTelpon = '';
  String alamat = '';
  Uint8List? fotoProfil;
  bool profileNeedsSync = false;

  // Data lama yang masih digunakan oleh beberapa layar aplikasi.
  int koin = 0;
  double saldo = 0;
  double saldoTertahan = 0;
  int totalSetor = 0;
  double beratTotal = 0;
  bool hasPin = false;

  bool _sudahLoad = false;

  void resetLoadFlag() => _sudahLoad = false;

  String _photoKey(String accountEmail) {
    final normalizedEmail = accountEmail.trim().toLowerCase();
    return 'fotoProfilBase64_${Uri.encodeComponent(normalizedEmail)}';
  }

  Future<void> load() async {
    if (_sudahLoad) return;

    final prefs = await SharedPreferences.getInstance();

    nama = prefs.getString('nama') ?? '';

    // Login menyimpan email dengan key user_email.
    // Key email dipakai sebagai fallback untuk data lama.
    email = prefs.getString('user_email') ??
        prefs.getString('email') ??
        '';

    noTelpon = prefs.getString('noTelpon') ?? '';
    alamat = prefs.getString('alamat') ?? '';
    profileNeedsSync = prefs.getBool('profileNeedsSync') ?? false;

    koin = prefs.getInt('koin') ?? 0;
    saldo = prefs.getDouble('saldo') ?? 0;
    saldoTertahan = prefs.getDouble('saldoTertahan') ?? 0;
    totalSetor = prefs.getInt('totalSetor') ?? 0;
    beratTotal = prefs.getDouble('beratTotal') ?? 0;
    hasPin = prefs.getBool('hasPin') ?? false;

    final hasAccountEmail = email.trim().isNotEmpty;

    // Jika email tersedia, gunakan penyimpanan foto per akun.
    // Jika email belum tersedia, gunakan key lama sebagai fallback.
    final accountPhotoKey = hasAccountEmail
        ? _photoKey(email)
        : 'fotoProfilBase64';

    String? encodedPhoto = prefs.getString(accountPhotoKey);

    // Migrasikan foto dari key lama ke key per akun.
    if (hasAccountEmail &&
        (encodedPhoto == null || encodedPhoto.isEmpty)) {
      final legacyPhoto = prefs.getString('fotoProfilBase64');

      if (legacyPhoto != null && legacyPhoto.isNotEmpty) {
        encodedPhoto = legacyPhoto;
        await prefs.setString(accountPhotoKey, legacyPhoto);
      }
    }

    if (encodedPhoto == null || encodedPhoto.isEmpty) {
      fotoProfil = null;
    } else {
      try {
        fotoProfil = base64Decode(encodedPhoto);
      } on FormatException {
        fotoProfil = null;
        await prefs.remove(accountPhotoKey);
      }
    }

    // Hapus path foto lama yang sudah tidak digunakan.
    await prefs.remove('fotoProfil');

    // Key global lama hanya dihapus setelah email akun tersedia
    // dan data sudah dimigrasikan ke key per akun.
    if (hasAccountEmail) {
      await prefs.remove('fotoProfilBase64');
    }

    _sudahLoad = true;
  }

  Future<void> simpan() async {
    final prefs = await SharedPreferences.getInstance();

    await prefs.setString('nama', nama);
    await prefs.setString('email', email);
    await prefs.setString('user_email', email);
    await prefs.setString('noTelpon', noTelpon);
    await prefs.setString('alamat', alamat);
    await prefs.setBool('profileNeedsSync', profileNeedsSync);

    await prefs.setInt('koin', koin);
    await prefs.setDouble('saldo', saldo);
    await prefs.setDouble('saldoTertahan', saldoTertahan);
    await prefs.setInt('totalSetor', totalSetor);
    await prefs.setDouble('beratTotal', beratTotal);
    await prefs.setBool('hasPin', hasPin);

    // Gunakan key berdasarkan email.
    // Jika email belum tersedia, gunakan key lama sebagai fallback.
    final photoKey = email.trim().isEmpty
        ? 'fotoProfilBase64'
        : _photoKey(email);

    if (fotoProfil != null && fotoProfil!.isNotEmpty) {
      await prefs.setString(
        photoKey,
        base64Encode(fotoProfil!),
      );
    } else {
      await prefs.remove(photoKey);
    }

    // Setelah memakai key per akun, key global lama tidak diperlukan.
    if (email.trim().isNotEmpty) {
      await prefs.remove('fotoProfilBase64');
    }

    await prefs.remove('fotoProfil');

    _sudahLoad = true;
  }

  Future<void> tambahSetor({
    required int koinDapat,
    required double rupiahDapat,
    required double berat,
  }) async {
    koin += koinDapat;
    saldo += rupiahDapat;
    totalSetor += 1;
    beratTotal += berat;

    await simpan();
  }

  Future<void> tukarKoin({
    required int koinDipakai,
    required double rupiahDapat,
  }) async {
    koin -= koinDipakai;
    saldo += rupiahDapat;

    await simpan();
  }

  /// Menghapus sesi akun aktif tanpa menghapus foto akun.
  Future<void> clearSession() async {
    final prefs = await SharedPreferences.getInstance();

    // Hapus data sesi login.
    await prefs.remove('token');
    await prefs.remove('user_name');
    await prefs.remove('user_email');
    await prefs.remove('user_role');
    await prefs.remove('setor_in_chat_history_v1');

    // Hapus data akun aktif dari memori dan key aktif.
    // Foto per akun tidak dihapus.
    await prefs.remove('nama');
    await prefs.remove('email');
    await prefs.remove('noTelpon');
    await prefs.remove('alamat');
    await prefs.remove('profileNeedsSync');
    await prefs.remove('koin');
    await prefs.remove('saldo');
    await prefs.remove('saldoTertahan');
    await prefs.remove('totalSetor');
    await prefs.remove('beratTotal');
    await prefs.remove('hasPin');

    nama = '';
    email = '';
    noTelpon = '';
    alamat = '';
    fotoProfil = null;
    profileNeedsSync = false;
    koin = 0;
    saldo = 0;
    saldoTertahan = 0;
    totalSetor = 0;
    beratTotal = 0;
    hasPin = false;
    _sudahLoad = false;
  }

  /// Menghapus seluruh data aplikasi.
  /// Method ini bukan untuk logout biasa.
  Future<void> reset() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();

    nama = '';
    email = '';
    noTelpon = '';
    alamat = '';
    fotoProfil = null;
    profileNeedsSync = false;
    koin = 0;
    saldo = 0;
    saldoTertahan = 0;
    totalSetor = 0;
    beratTotal = 0;
    hasPin = false;
    _sudahLoad = false;
  }
}