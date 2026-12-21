import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../services/api_service.dart';
import 'app_theme.dart';
import 'login_screen.dart';
import 'new_password_screen.dart';

class OtpScreen extends StatefulWidget {
  final String email;
  final String source;
  final int initialCooldownSeconds;

  const OtpScreen({
    super.key,
    required this.email,
    required this.source,
    this.initialCooldownSeconds = 60,
  });

  @override
  State<OtpScreen> createState() => _OtpScreenState();
}

class _OtpScreenState extends State<OtpScreen> {
  final List<TextEditingController> _controllers =
      List.generate(6, (_) => TextEditingController());
  final List<FocusNode> _focusNodes = List.generate(6, (_) => FocusNode());
  bool _isLoading = false;
  bool _isResending = false;
  int _cooldownSeconds = 0;
  Timer? _cooldownTimer;

  @override
  void initState() {
    super.initState();
    if (widget.initialCooldownSeconds > 0) {
      _startCooldown(widget.initialCooldownSeconds);
    }
  }

  void _startCooldown(int seconds) {
    _cooldownTimer?.cancel();
    if (seconds <= 0) {
      setState(() => _cooldownSeconds = 0);
      return;
    }
    setState(() => _cooldownSeconds = seconds);
    _cooldownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_cooldownSeconds <= 1) {
        timer.cancel();
        setState(() => _cooldownSeconds = 0);
      } else {
        setState(() => _cooldownSeconds -= 1);
      }
    });
  }

  String _maskEmail(String email) {
    final parts = email.split('@');
    if (parts.length != 2) return email;
    final name = parts[0];
    final masked = name.length <= 2
        ? name
        : '${name.substring(0, 2)}${'*' * (name.length - 2)}';
    return '$masked@${parts[1]}';
  }

  Future<void> _handleResend() async {
    if (_isResending || _cooldownSeconds > 0) return;
    FocusScope.of(context).unfocus();
    setState(() => _isResending = true);
    final result = widget.source == 'reset_password'
        ? await ApiService().resendPasswordOtp(widget.email)
        : await ApiService().resendOtp(widget.email);
    if (!mounted) return;
    setState(() => _isResending = false);

    if (result['success'] == true) {
      for (final controller in _controllers) {
        controller.clear();
      }
      _focusNodes.first.requestFocus();
      final nextCooldown = result['resend_after_seconds'] is int
          ? result['resend_after_seconds'] as int
          : 60;
      _startCooldown(nextCooldown);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(
          (result['message'] ?? 'Kode OTP baru telah dikirim ke email Anda.')
              .toString(),
        ),
        backgroundColor: kPrimary,
        behavior: SnackBarBehavior.floating,
      ));
    } else {
      final retryAfter = result['retry_after'];
      if (retryAfter is int && retryAfter > 0) {
        _startCooldown(retryAfter);
      }
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(
          (result['message'] ?? 'Gagal mengirim ulang kode OTP.').toString(),
        ),
        backgroundColor: kDanger,
        behavior: SnackBarBehavior.floating,
      ));
    }
  }

  Future<void> _handleConfirm() async {
    final otp = _controllers.map((controller) => controller.text).join();
    if (otp.length < 6) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Masukkan 6 digit kode OTP.')),
      );
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() => _isLoading = true);
    final result = widget.source == 'reset_password'
        ? await ApiService().verifyResetOtp(widget.email, otp)
        : await ApiService().verifyOtp(widget.email, otp);
    if (!mounted) return;
    setState(() => _isLoading = false);
    if (result['success'] == true) {
      if (widget.source == 'register') {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Akun berhasil diaktifkan. Silakan masuk.'),
          backgroundColor: kPrimary,
          behavior: SnackBarBehavior.floating,
        ));
        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(builder: (_) => const LoginScreen()),
          (route) => false,
        );
      } else if (widget.source == 'reset_password') {
        final resetToken = result['reset_token']?.toString();
        if (resetToken == null || resetToken.isEmpty) {
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text('Sesi reset tidak diterima. Silakan minta OTP baru.'),
            backgroundColor: kDanger,
            behavior: SnackBarBehavior.floating,
          ));
          return;
        }
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => NewPasswordScreen(
              email: widget.email,
              resetToken: resetToken,
            ),
          ),
        );
      }
    } else {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content:
            Text((result['message'] ?? 'Kode OTP belum sesuai.').toString()),
        backgroundColor: kDanger,
        behavior: SnackBarBehavior.floating,
      ));
    }
  }

  void _handleOtpChanged(int index, String rawValue) {
    final digits = rawValue.replaceAll(RegExp(r'\D'), '');
    if (digits.length > 1) {
      final count = digits.length > 6 ? 6 : digits.length;
      for (var i = 0; i < 6; i++) {
        _controllers[i].text = i < count ? digits[i] : '';
      }
      final nextIndex = count >= 6 ? 5 : count;
      _focusNodes[nextIndex].requestFocus();
      return;
    }

    if (_controllers[index].text != digits) {
      _controllers[index].text = digits;
      _controllers[index].selection =
          TextSelection.collapsed(offset: digits.length);
    }

    if (digits.isNotEmpty && index < 5) {
      _focusNodes[index + 1].requestFocus();
    } else if (digits.isEmpty && index > 0) {
      _focusNodes[index - 1].requestFocus();
    }
  }

  Widget _buildOtpBox(int index) => TextField(
        controller: _controllers[index],
        focusNode: _focusNodes[index],
        textAlign: TextAlign.center,
        keyboardType: TextInputType.number,
        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
        style: const TextStyle(
          fontSize: 18.7,
          fontWeight: FontWeight.w800,
          color: kText,
        ),
        decoration: InputDecoration(
          counterText: '',
          contentPadding: EdgeInsets.zero,
          filled: true,
          fillColor: kSurface,
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: const BorderSide(color: kBorder),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: const BorderSide(color: kPrimary, width: 1.5),
          ),
        ),
        onChanged: (value) => _handleOtpChanged(index, value),
      );

  @override
  void dispose() {
    _cooldownTimer?.cancel();
    for (final controller in _controllers) {
      controller.dispose();
    }
    for (final node in _focusNodes) {
      node.dispose();
    }
    super.dispose();
  }

  Widget _buildResendSection() {
    return Wrap(
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 4,
      children: [
        const Text(
          'Belum menerima OTP? Cek folder Spam atau',
          style: TextStyle(color: kTextSoft, fontSize: 12, height: 1.4),
        ),
        if (_cooldownSeconds > 0)
          Text(
            'kirim ulang dalam ${_cooldownSeconds}d',
            style: const TextStyle(
              color: kTextSoft,
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          )
        else
          TextButton(
            onPressed: _isResending ? null : _handleResend,
            style: TextButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            child: _isResending
                ? const SizedBox(
                    width: 14,
                    height: 14,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Text(
                    'Kirim ulang OTP',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: kBg,
        body: SafeArea(
          child: LayoutBuilder(builder: (context, constraints) {
            final horizontal = constraints.maxWidth > 600 ? 72.0 : 22.0;
            return SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(horizontal, 8, horizontal, 24),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 460),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Align(
                        alignment: Alignment.centerLeft,
                        child: IconButton(
                          tooltip: 'Kembali',
                          onPressed: () => Navigator.pop(context),
                          visualDensity: VisualDensity.compact,
                          icon: const Icon(
                            Icons.arrow_back,
                            size: 23.6,
                            color: kText,
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Container(
                        height: 34,
                        decoration: BoxDecoration(
                          color: kPrimaryLight,
                          borderRadius: BorderRadius.circular(9),
                        ),
                        child: const Center(
                          child: Icon(
                            Icons.eco_rounded,
                            color: kPrimary,
                            size: 18.9,
                          ),
                        ),
                      ),
                      const SizedBox(height: 15),
                      Text(
                        widget.source == 'register'
                            ? 'VERIFIKASI AKUN'
                            : 'BANTUAN AKUN',
                        style: const TextStyle(
                          color: kPrimary,
                          fontSize: 11.2,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1.1,
                        ),
                      ),
                      const SizedBox(height: 5),
                      const Text(
                        'Verifikasi kode OTP',
                        style: TextStyle(
                          color: kText,
                          fontSize: 23.1,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        'Kami mengirim kode verifikasi ke ${_maskEmail(widget.email)}. Kode berlaku selama 5 menit.',
                        style: const TextStyle(
                          color: kTextSoft,
                          fontSize: 13.8,
                          height: 1.45,
                        ),
                      ),
                      const SizedBox(height: 21),
                      const Text(
                        'Masukkan kode OTP',
                        style: TextStyle(
                          color: kText,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 9),
                      Row(
                        children: List.generate(
                          6,
                          (index) => Expanded(
                            child: Padding(
                              padding:
                                  EdgeInsets.only(right: index == 5 ? 0 : 6),
                              child: SizedBox(
                                height: 48,
                                child: _buildOtpBox(index),
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 13),
                      _buildResendSection(),
                      const SizedBox(height: 19),
                      SizedBox(
                        height: 46,
                        child: FilledButton(
                          onPressed: _isLoading ? null : _handleConfirm,
                          child: _isLoading
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : const Text('Konfirmasi'),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          }),
        ),
      );
}
