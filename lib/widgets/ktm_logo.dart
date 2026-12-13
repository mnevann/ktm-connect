import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// Logo KTM. Kalau file assets/images/logo_ktm.png sudah ada, file itu yang dipakai.
/// Kalau belum, tampil placeholder lingkaran emas bertuliskan "KTM".
class KtmLogo extends StatelessWidget {
  const KtmLogo({super.key, this.size = 140});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Image.asset(
      'assets/images/logo_ktm.png',
      width: size,
      height: size,
      fit: BoxFit.contain,
      errorBuilder: (context, error, stack) => _Placeholder(size: size),
    );
  }
}

class _Placeholder extends StatelessWidget {
  const _Placeholder({required this.size});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: AppColors.gold, width: 4),
      ),
      alignment: Alignment.center,
      child: Text(
        'KTM',
        style: TextStyle(
          color: AppColors.gold,
          fontSize: size * 0.26,
          fontWeight: FontWeight.w700,
          letterSpacing: 2,
        ),
      ),
    );
  }
}
