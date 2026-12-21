import 'dart:math';

import 'package:flutter/material.dart';

import 'app_theme.dart';

/// A small local challenge used to prevent accidental and automated form submits.
/// It intentionally has no API dependency so the existing auth contract remains unchanged.
class CaptchaField extends StatefulWidget {
  const CaptchaField({super.key, required this.controller});

  final TextEditingController controller;

  @override
  State<CaptchaField> createState() => _CaptchaFieldState();
}

class _CaptchaFieldState extends State<CaptchaField> {
  final _random = Random();
  late int _first;
  late int _second;
  late String _operator;
  late int _answer;

  @override
  void initState() {
    super.initState();
    _newChallenge();
  }

  void _newChallenge() {
    _first = 2 + _random.nextInt(8);
    _second = 1 + _random.nextInt(8);
    final add = _random.nextBool();
    _operator = add ? '+' : '−';
    _answer = add ? _first + _second : _first - _second;
  }

  void _refresh() {
    setState(() {
      _newChallenge();
      widget.controller.clear();
    });
  }

  String? _validate(String? value) {
    final answer = int.tryParse((value ?? '').trim());
    if (answer == null) return 'CAPTCHA wajib diisi.';
    if (answer != _answer) return 'Jawaban CAPTCHA belum tepat.';
    return null;
  }

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Padding(
            padding: EdgeInsets.only(bottom: 6),
            child: Text(
              'Verifikasi keamanan',
              style: TextStyle(color: kText, fontSize: 12.5, fontWeight: FontWeight.w700),
            ),
          ),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: TextFormField(
                  controller: widget.controller,
                  keyboardType: TextInputType.number,
                  textInputAction: TextInputAction.done,
                  validator: _validate,
                  decoration: InputDecoration(
                    hintText: 'Jawaban',
                    prefixIcon: const Icon(Icons.security_outlined, size: 20),
                    prefixText: '$_first $_operator $_second =  ',
                    prefixStyle: const TextStyle(color: kText, fontWeight: FontWeight.w700),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              IconButton(
                tooltip: 'Ganti CAPTCHA',
                onPressed: _refresh,
                visualDensity: VisualDensity.compact,
                padding: const EdgeInsets.all(12),
                icon: const Icon(Icons.refresh_rounded),
              ),
            ],
          ),
        ],
      );
}
