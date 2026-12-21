import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../services/api_service.dart';
import 'app_theme.dart';

class _ScheduleStatus {
  const _ScheduleStatus({
    required this.label,
    required this.description,
    required this.dotColor,
    required this.bgColor,
    required this.fgColor,
  });

  final String label;
  final String description;
  final Color dotColor;
  final Color bgColor;
  final Color fgColor;
}

class RumahHijauScreen extends StatefulWidget {
  const RumahHijauScreen({super.key});

  @override
  State<RumahHijauScreen> createState() => _RumahHijauScreenState();
}

class _RumahHijauScreenState extends State<RumahHijauScreen> {
  Map<String, dynamic>? _place;
  List<Map<String, dynamic>> _schedule = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    final result = await ApiService().getBankSampah();
    if (!mounted) return;
    if (result['success'] != true) {
      setState(() {
        _error = result['message']?.toString() ??
            'Informasi Rumah Hijau belum dapat dimuat.';
        _loading = false;
      });
      return;
    }
    final raw = result['data'];
    final list = raw is List ? raw : (raw is Map ? [raw] : <dynamic>[]);
    final matches = list.whereType<Map>().where((bank) =>
        (bank['nama_bank'] ?? '')
            .toString()
            .toLowerCase()
            .contains('rumah hijau'));
    final selected = matches.isEmpty ? null : matches.first;
    if (selected == null) {
      setState(() {
        _error = 'Data mitra Rumah Hijau belum tersedia dari server.';
        _loading = false;
      });
      return;
    }
    final place = Map<String, dynamic>.from(selected);
    final schedules = place['jadwal_operasional'];
    setState(() {
      _place = place;
      _schedule = schedules is List
          ? schedules
              .whereType<Map>()
              .map((e) => Map<String, dynamic>.from(e))
              .toList()
          : [];
      _loading = false;
    });
  }

  Future<void> _open(String value) async {
    final uri = Uri.parse(value);
    if (!await launchUrl(uri, mode: LaunchMode.externalApplication) &&
        mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Aplikasi tujuan tidak dapat dibuka.')),
      );
    }
  }

  String _phoneDigits(String value) =>
      value.replaceAll(RegExp(r'[^0-9]'), '').replaceFirst(RegExp(r'^0'), '62');

  String _time(dynamic value) {
    final text = value?.toString() ?? '';
    return text.length >= 5 ? text.substring(0, 5).replaceAll(':', '.') : text;
  }

  String _timeComparable(dynamic value) {
    final text = value?.toString() ?? '';
    if (text.length >= 8) return text.substring(0, 8);
    if (text.length == 5) return '$text:00';
    return text;
  }

  _ScheduleStatus _resolveStatus(Map<String, dynamic>? next) {
    if (next == null) {
      return const _ScheduleStatus(
        label: 'Belum diumumkan',
        description:
            'Petugas belum mengumumkan jadwal setor berikutnya. Hubungi Rumah Hijau jika perlu kepastian.',
        dotColor: Color(0xFFDDE5C9),
        bgColor: Color(0xFF45553E),
        fgColor: Color(0xFFF2F2E6),
      );
    }

    final isEmergency = next['ditutup_darurat'] == true;
    final dateStr = (next['tanggal'] ?? '').toString();
    final jamBuka = _timeComparable(next['jam_buka']);
    final jamTutup = _timeComparable(next['jam_tutup']);

    final nowWib = DateTime.now().toUtc().add(const Duration(hours: 7));
    final todayStr =
        '${nowWib.year.toString().padLeft(4, '0')}-${nowWib.month.toString().padLeft(2, '0')}-${nowWib.day.toString().padLeft(2, '0')}';
    final nowTimeStr =
        '${nowWib.hour.toString().padLeft(2, '0')}:${nowWib.minute.toString().padLeft(2, '0')}:${nowWib.second.toString().padLeft(2, '0')}';

    if (isEmergency) {
      return const _ScheduleStatus(
        label: 'Ditutup darurat',
        description: 'Pelayanan pada jadwal ini sedang ditutup sementara oleh petugas.',
        dotColor: Color(0xFFEBA59A),
        bgColor: Color(0xFF6B3E37),
        fgColor: Colors.white,
      );
    }

    if (dateStr.isNotEmpty && dateStr == todayStr) {
      if (nowTimeStr.compareTo(jamBuka) >= 0 &&
          nowTimeStr.compareTo(jamTutup) < 0) {
        return _ScheduleStatus(
          label: 'Sedang buka',
          description:
              'Pelayanan berlangsung hari ini hingga pukul ${_time(jamTutup)} WIB.',
          dotColor: const Color(0xFFB7E76B),
          bgColor: const Color(0xFF1F5738),
          fgColor: Colors.white,
        );
      }
      if (nowTimeStr.compareTo(jamBuka) < 0) {
        return _ScheduleStatus(
          label: 'Buka hari ini',
          description:
              'Pelayanan dimulai hari ini pukul ${_time(jamBuka)} WIB.',
          dotColor: const Color(0xFFF3C876),
          bgColor: const Color(0xFF614B23),
          fgColor: Colors.white,
        );
      }
      return _ScheduleStatus(
        label: 'Sudah tutup',
        description:
            'Pelayanan hari ini selesai pada pukul ${_time(jamTutup)} WIB.',
        dotColor: const Color(0xFFEBA59A),
        bgColor: const Color(0xFF6B3E37),
        fgColor: Colors.white,
      );
    }

    return _ScheduleStatus(
      label: 'Akan datang',
      description:
          'Jadwal terdekat pada ${(next['hari'] ?? dateStr).toString()}.',
      dotColor: const Color(0xFFF3C876),
      bgColor: const Color(0xFF45553E),
      fgColor: Colors.white,
    );
  }

  Widget _buildHeroCard({
    required String address,
    required String phone,
    required _ScheduleStatus status,
  }) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: kPrimaryDark,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: status.bgColor,
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 7,
                      height: 7,
                      decoration: BoxDecoration(
                        color: status.dotColor,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      status.label,
                      style: TextStyle(
                        color: status.fgColor,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
              const Spacer(),
              const Icon(
                Icons.eco_outlined,
                color: Color(0xFFDDE5C9),
                size: 24,
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            (_place?['nama_bank'] ?? 'Bank Sampah Rumah Hijau').toString(),
            style: const TextStyle(
              color: Colors.white,
              fontSize: 22,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.3,
              height: 1.2,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            address.isEmpty ? 'Alamat belum tersedia.' : address,
            style: const TextStyle(
              color: Color(0xFFE5E7D8),
              fontSize: 13.5,
              height: 1.45,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            status.description,
            style: const TextStyle(
              color: Color(0xFFC4CEC0),
              fontSize: 12.5,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 18),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              FilledButton.icon(
                onPressed: address.isEmpty
                    ? null
                    : () => _open(
                          'https://www.google.com/maps/dir/?api=1&destination=${Uri.encodeComponent(address)}',
                        ),
                icon: const Icon(Icons.directions_outlined, size: 18),
                label: const Text('Petunjuk arah'),
                style: FilledButton.styleFrom(
                  backgroundColor: kSurface,
                  foregroundColor: kPrimaryDark,
                  minimumSize: const Size(0, 44),
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                ),
              ),
              if (phone.isNotEmpty)
                OutlinedButton.icon(
                  onPressed: () =>
                      _open('https://wa.me/${_phoneDigits(phone)}'),
                  icon: const Icon(Icons.chat_outlined, size: 18),
                  label: const Text('WhatsApp'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.white,
                    side: const BorderSide(color: Color(0xFF7D8B75)),
                    minimumSize: const Size(0, 44),
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildFeaturedSchedule(Map<String, dynamic> item) {
    final note = (item['catatan'] ?? '').toString().trim();
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: kSurface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: kPrimary.withValues(alpha: 0.4)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: kPrimaryLight,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.event_available_outlined,
                  color: kPrimary,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      (item['hari'] ?? item['tanggal'] ?? 'Jadwal setor')
                          .toString(),
                      style: const TextStyle(
                        color: kText,
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${_time(item['jam_buka'])} – ${_time(item['jam_tutup'])} WIB',
                      style: const TextStyle(
                        color: kPrimary,
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (note.isNotEmpty) ...[
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(11),
              decoration: BoxDecoration(
                color: kBg,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                note,
                style: const TextStyle(
                  color: kTextSoft,
                  fontSize: 12.5,
                  height: 1.4,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildEmptySchedule(String phone) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: kSurface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: kBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: kPrimaryLight,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.event_busy_outlined,
                  color: kPrimary,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Text(
                  'Belum ada jadwal mendatang',
                  style: TextStyle(
                    color: kText,
                    fontSize: 14.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          const Text(
            'Jadwal setor akan tampil di sini setelah diumumkan petugas. Anda bisa menanyakan waktu pelayanan terdekat lewat WhatsApp.',
            style: TextStyle(
              color: kTextSoft,
              fontSize: 13,
              height: 1.45,
            ),
          ),
          if (phone.isNotEmpty) ...[
            const SizedBox(height: 12),
            TextButton.icon(
              onPressed: () => _open('https://wa.me/${_phoneDigits(phone)}'),
              icon: const Icon(Icons.chat_outlined, size: 17),
              label: const Text('Tanya jadwal lewat WhatsApp'),
              style: TextButton.styleFrom(
                foregroundColor: kPrimary,
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
              ),
            ),
          ],
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final address = (_place?['alamat'] ?? '').toString();
    final phone = (_place?['no_telepon'] ?? '').toString().trim();
    final nextSchedule = _schedule.isEmpty ? null : _schedule.first;
    final status = _resolveStatus(nextSchedule);

    return Scaffold(
      backgroundColor: kBg,
      appBar: AppBar(
        title: const Text('Rumah Hijau'),
        backgroundColor: kBg,
        foregroundColor: kText,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        actions: [
          IconButton(
            onPressed: _loading ? null : _load,
            tooltip: 'Muat ulang',
            icon: const Icon(Icons.refresh_rounded, size: 22),
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: kPrimary))
          : _error != null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(28),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.location_off_outlined,
                          color: kTextSoft,
                          size: 46,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          _error!,
                          textAlign: TextAlign.center,
                          style: const TextStyle(color: kTextSoft, height: 1.4),
                        ),
                        const SizedBox(height: 14),
                        OutlinedButton.icon(
                          onPressed: _load,
                          icon: const Icon(Icons.refresh),
                          label: const Text('Coba lagi'),
                        ),
                      ],
                    ),
                  ),
                )
              : RefreshIndicator(
                  onRefresh: _load,
                  color: kPrimary,
                  child: ListView(
                    physics: const AlwaysScrollableScrollPhysics(
                      parent: BouncingScrollPhysics(),
                    ),
                    padding: const EdgeInsets.fromLTRB(18, 8, 18, 32),
                    children: [
                      _buildHeroCard(
                        address: address,
                        phone: phone,
                        status: status,
                      ),
                      const SizedBox(height: 24),
                      const Text(
                        'Jadwal setor',
                        style: TextStyle(
                          color: kText,
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 10),
                      if (nextSchedule == null)
                        _buildEmptySchedule(phone)
                      else ...[
                        _buildFeaturedSchedule(nextSchedule),
                        if (_schedule.length > 1) ...[
                          const SizedBox(height: 16),
                          const Text(
                            'Jadwal lainnya',
                            style: TextStyle(
                              color: kTextSoft,
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 8),
                          ..._schedule.skip(1).map((s) {
                            final note = (s['catatan'] ?? '').toString().trim();
                            return Container(
                              margin: const EdgeInsets.only(bottom: 8),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 12,
                              ),
                              decoration: BoxDecoration(
                                color: kSurface,
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(color: kBorder),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          (s['hari'] ?? s['tanggal'] ?? '')
                                              .toString(),
                                          style: const TextStyle(
                                            color: kText,
                                            fontWeight: FontWeight.w700,
                                            fontSize: 13.5,
                                          ),
                                        ),
                                      ),
                                      Text(
                                        '${_time(s['jam_buka'])} – ${_time(s['jam_tutup'])} WIB',
                                        style: const TextStyle(
                                          color: kPrimary,
                                          fontWeight: FontWeight.w700,
                                          fontSize: 12.5,
                                        ),
                                      ),
                                    ],
                                  ),
                                  if (note.isNotEmpty) ...[
                                    const SizedBox(height: 4),
                                    Text(
                                      note,
                                      style: const TextStyle(
                                        color: kTextSoft,
                                        fontSize: 12,
                                        height: 1.35,
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            );
                          }),
                        ],
                      ],
                      const SizedBox(height: 16),
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: kPrimaryLight.withValues(alpha: 0.6),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(
                              Icons.info_outline_rounded,
                              color: kPrimary,
                              size: 18,
                            ),
                            SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                'Bawa sampah yang sudah bersih dan terpilah sesuai jenisnya. Seluruh jam operasional mengikuti waktu WIB.',
                                style: TextStyle(
                                  color: kTextSoft,
                                  fontSize: 12.5,
                                  height: 1.4,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
    );
  }
}
