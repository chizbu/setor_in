import 'package:flutter/material.dart';

import '../../services/api_service.dart';
import 'app_theme.dart';

class AktivitasScreen extends StatefulWidget {
  const AktivitasScreen({super.key});

  @override
  State<AktivitasScreen> createState() => _AktivitasScreenState();
}

class _AktivitasScreenState extends State<AktivitasScreen> {
  bool _isLoading = true;
  String? _errorMessage;
  List<Map<String, dynamic>> _activities = [];

  @override
  void initState() {
    super.initState();
    _loadActivities();
  }

  Future<void> _loadActivities() async {
    if (mounted) {
      setState(() {
        _isLoading = true;
        _errorMessage = null;
      });
    }

    final result = await ApiService().getAktivitas(limit: 50);

    if (!mounted) return;

    if (result['success'] == true) {
      final data = result['data'];
      setState(() {
        _activities = data is List
            ? data.whereType<Map>().map((item) {
                return Map<String, dynamic>.from(item);
              }).toList()
            : <Map<String, dynamic>>[];
        _isLoading = false;
      });
    } else {
      setState(() {
        _isLoading = false;
        _errorMessage =
            result['message']?.toString() ?? 'Aktivitas belum dapat dimuat.';
      });
    }
  }

  IconData _iconFor(String type) {
    final normalized = type.toLowerCase();

    if (normalized.contains('setor') || normalized.contains('deposit')) {
      return Icons.recycling_rounded;
    }

    if (normalized.contains('tarik') ||
        normalized.contains('penarikan') ||
        normalized.contains('saldo')) {
      return Icons.account_balance_wallet_outlined;
    }

    if (normalized.contains('notifikasi') || normalized.contains('informasi')) {
      return Icons.notifications_none_rounded;
    }

    return Icons.history_rounded;
  }

  Color _colorFor(String status) {
    final normalized = status.toLowerCase();

    if (normalized.contains('selesai') ||
        normalized.contains('berhasil') ||
        normalized.contains('sukses')) {
      return kPrimary;
    }

    if (normalized.contains('proses') || normalized.contains('pending')) {
      return kWarning;
    }

    if (normalized.contains('tolak') ||
        normalized.contains('batal') ||
        normalized.contains('gagal')) {
      return kDanger;
    }

    return kPrimaryDark;
  }

  String _formatDate(dynamic value) {
    if (value == null || value.toString().trim().isEmpty) {
      return 'Waktu belum tersedia';
    }

    final parsed = DateTime.tryParse(value.toString());
    if (parsed == null) return value.toString();

    final local = parsed.toLocal();
    final day = local.day.toString().padLeft(2, '0');
    final month = local.month.toString().padLeft(2, '0');
    final hour = local.hour.toString().padLeft(2, '0');
    final minute = local.minute.toString().padLeft(2, '0');

    return '$day/$month/${local.year} • $hour:$minute';
  }

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.history_rounded,
              size: 48,
              color: kTextSoft.withValues(alpha: .7),
            ),
            const SizedBox(height: 12),
            const Text(
              'Belum ada aktivitas',
              style: TextStyle(
                color: kText,
                fontSize: AppTypography.body,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 4),
            const Text(
              'Aktivitas penting dari akunmu akan muncul di sini.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: kTextSoft,
                fontSize: AppTypography.caption,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildErrorState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.cloud_off_rounded,
              size: 44,
              color: kWarning,
            ),
            const SizedBox(height: 12),
            Text(
              _errorMessage ?? 'Aktivitas belum dapat dimuat.',
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: kTextSoft,
                fontSize: AppTypography.caption,
              ),
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: _loadActivities,
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('Coba lagi'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildActivityTile(Map<String, dynamic> item) {
    final type = (item['type'] ?? item['source'] ?? '').toString();
    final status = (item['status'] ?? '').toString();
    final color = _colorFor(status);

    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
      leading: Container(
        width: 42,
        height: 42,
        decoration: BoxDecoration(
          color: kPrimaryLight,
          borderRadius: BorderRadius.circular(13),
        ),
        child: Icon(
          _iconFor(type),
          color: kPrimaryDark,
          size: AppIconSize.md,
        ),
      ),
      title: Text(
        (item['title'] ?? 'Aktivitas akun').toString(),
        style: const TextStyle(
          color: kText,
          fontSize: AppTypography.caption,
          fontWeight: FontWeight.w800,
        ),
      ),
      subtitle: Padding(
        padding: const EdgeInsets.only(top: 4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              (item['subtitle'] ?? '').toString(),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: kTextSoft,
                fontSize: AppTypography.overline,
              ),
            ),
            const SizedBox(height: 3),
            Text(
              _formatDate(item['created_at'] ?? item['date']),
              style: const TextStyle(
                color: kTextSoft,
                fontSize: AppTypography.overline,
              ),
            ),
          ],
        ),
      ),
      trailing: status.isEmpty
          ? null
          : Text(
              status,
              style: TextStyle(
                color: color,
                fontSize: AppTypography.overline,
                fontWeight: FontWeight.w700,
              ),
            ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kBg,
      appBar: AppBar(
        backgroundColor: kBg,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          onPressed: () => Navigator.pop(context),
          icon: const Icon(
            Icons.arrow_back,
            color: kText,
          ),
        ),
        title: const Text(
          'Aktivitas terakhir',
          style: TextStyle(
            color: kText,
            fontSize: AppTypography.subtitle,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
      body: _isLoading
          ? const Center(
              child: CircularProgressIndicator(color: kPrimary),
            )
          : _errorMessage != null
              ? _buildErrorState()
              : RefreshIndicator(
                  onRefresh: _loadActivities,
                  color: kPrimary,
                  child: _activities.isEmpty
                      ? ListView(
                          physics: const AlwaysScrollableScrollPhysics(),
                          children: [
                            SizedBox(
                              height: MediaQuery.sizeOf(context).height * .65,
                              child: _buildEmptyState(),
                            ),
                          ],
                        )
                      : ListView.separated(
                          physics: const AlwaysScrollableScrollPhysics(),
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          itemCount: _activities.length,
                          separatorBuilder: (_, __) => const Divider(
                            height: 1,
                            indent: 82,
                          ),
                          itemBuilder: (context, index) {
                            return _buildActivityTile(_activities[index]);
                          },
                        ),
                ),
    );
  }
}
