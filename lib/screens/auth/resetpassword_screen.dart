import 'package:flutter/material.dart';

import '../../services/api_service.dart';
import 'app_theme.dart';
import 'otp_screen.dart';

class ResetPasswordScreen extends StatefulWidget {
  const ResetPasswordScreen({super.key});

  @override
  State<ResetPasswordScreen> createState() => _ResetPasswordScreenState();
}

class _ResetPasswordScreenState extends State<ResetPasswordScreen> {
  final TextEditingController _emailController = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  bool _isLoading = false;

  Future<void> _handleNext() async {
    if (!_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() => _isLoading = true);

    final email = _emailController.text.trim().toLowerCase();
    final result = await ApiService().forgotPassword(email);

    if (!mounted) return;
    setState(() => _isLoading = false);

    if (result['success'] == true) {
      final resendAfter = result['resend_after_seconds'] is int
          ? result['resend_after_seconds'] as int
          : 60;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(
          (result['message'] ??
                  'Kode OTP reset kata sandi telah dikirim ke email Anda.')
              .toString(),
        ),
        backgroundColor: kPrimary,
        behavior: SnackBarBehavior.floating,
      ));
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => OtpScreen(
            email: email,
            source: 'reset_password',
            initialCooldownSeconds: resendAfter,
          ),
        ),
      );
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(
        (result['message'] ?? 'Gagal mengirim kode OTP reset kata sandi.')
            .toString(),
      ),
      backgroundColor: kDanger,
      behavior: SnackBarBehavior.floating,
    ));
  }

  @override
  void dispose() {
    _emailController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: kBg,
        body: SafeArea(
          child: LayoutBuilder(builder: (context, constraints) {
            final horizontal = constraints.maxWidth > 600 ? 72.0 : 22.0;
            return SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(horizontal, 8, horizontal, 28),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 460),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Align(
                          alignment: Alignment.centerLeft,
                          child: IconButton(
                            tooltip: 'Kembali',
                            onPressed: () => Navigator.pop(context),
                            padding: EdgeInsets.zero,
                            visualDensity: VisualDensity.compact,
                            icon: const Icon(Icons.arrow_back, size: 23.6),
                          ),
                        ),
                        const SizedBox(height: 10),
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
                        const SizedBox(height: 13),
                        const Text(
                          'BANTUAN AKUN',
                          style: TextStyle(
                            color: kPrimary,
                            fontSize: 11.2,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1.1,
                          ),
                        ),
                        const SizedBox(height: 5),
                        const Text(
                          'Lupa kata sandi?',
                          style: TextStyle(
                            color: kText,
                            fontSize: 22,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -.3,
                          ),
                        ),
                        const SizedBox(height: 4),
                        const Text(
                          'Masukkan email akunmu untuk memulai pemulihan akses.',
                          style: TextStyle(
                            color: kTextSoft,
                            fontSize: 13.8,
                            height: 1.4,
                          ),
                        ),
                        const SizedBox(height: 14),
                        Container(
                          padding: const EdgeInsets.all(11),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF4EEDF),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: const Color(0xFFE5DDC9)),
                          ),
                          child: const Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Icon(
                                Icons.info_outline_rounded,
                                color: kWarning,
                                size: 17.7,
                              ),
                              SizedBox(width: 7),
                              Expanded(
                                child: Text(
                                  'Kode OTP 6 digit akan dikirim ke email akunmu. Kode berlaku selama 5 menit.',
                                  style: TextStyle(
                                    color: kTextSoft,
                                    fontSize: 11.2,
                                    height: 1.4,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 15),
                        const Padding(
                          padding: EdgeInsets.only(bottom: 5),
                          child: Text(
                            'Email',
                            style: TextStyle(
                              color: kText,
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        TextFormField(
                          controller: _emailController,
                          keyboardType: TextInputType.emailAddress,
                          textInputAction: TextInputAction.done,
                          onFieldSubmitted: (_) =>
                              _isLoading ? null : _handleNext(),
                          decoration: const InputDecoration(
                            hintText: 'nama@email.com',
                            prefixIcon: Icon(
                              Icons.mail_outline_rounded,
                              size: 20.1,
                            ),
                          ),
                          validator: (value) {
                            final email = (value ?? '').trim();
                            if (email.isEmpty) return 'Email wajib diisi.';
                            if (!RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$')
                                .hasMatch(email)) {
                              return 'Format email tidak valid.';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 16),
                        SizedBox(
                          height: 46,
                          child: FilledButton(
                            onPressed: _isLoading ? null : _handleNext,
                            child: _isLoading
                                ? const SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Colors.white,
                                    ),
                                  )
                                : const Text('Kirim kode OTP'),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          }),
        ),
      );
}
