import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// Navigasi bawah yang melayang, di atas garis home iPhone.
/// Pasang di [Scaffold.bottomNavigationBar] dengan `extendBody: true`; daftar
/// di belakangnya perlu menambah `MediaQuery.paddingOf(context).bottom`.
class FloatingNavBar extends StatelessWidget {
  const FloatingNavBar({
    super.key,
    required this.selectedIndex,
    required this.onSelected,
    required this.destinations,
  });

  final int selectedIndex;
  final ValueChanged<int> onSelected;
  final List<NavigationDestination> destinations;

  /// Versi web di iPhone tidak melaporkan tinggi garis home (selalu 0), jadi
  /// jarak untuk iOS ditentukan di sini.
  static const _iosGap = 26.0;

  @override
  Widget build(BuildContext context) {
    final inset = MediaQuery.viewPaddingOf(context).bottom;
    final gap = defaultTargetPlatform == TargetPlatform.iOS
        ? math.max(_iosGap, inset - 8)
        : inset + 12;
    Color color(Set<WidgetState> states) =>
        states.contains(WidgetState.selected)
        ? AppColors.white
        : AppColors.goldLight;

    return Padding(
      padding: EdgeInsets.fromLTRB(20, 8, 20, gap),
      child: Align(
        heightFactor: 1,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(34),
              boxShadow: [
                BoxShadow(
                  color: AppColors.brownDeep.withValues(alpha: 0.28),
                  blurRadius: 18,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(34),
              child: MediaQuery.removePadding(
                context: context,
                removeBottom: true,
                child: NavigationBarTheme(
                  data: NavigationBarThemeData(
                    height: 68,
                    backgroundColor: AppColors.brown,
                    surfaceTintColor: Colors.transparent,
                    indicatorColor: AppColors.brownSoft,
                    iconTheme: WidgetStateProperty.resolveWith(
                      (states) => IconThemeData(color: color(states)),
                    ),
                    labelTextStyle: WidgetStateProperty.resolveWith(
                      (states) => TextStyle(
                        fontFamily: AppFonts.sans,
                        fontSize: 12,
                        color: color(states),
                        fontWeight: states.contains(WidgetState.selected)
                            ? FontWeight.w700
                            : FontWeight.w500,
                      ),
                    ),
                  ),
                  child: NavigationBar(
                    selectedIndex: selectedIndex,
                    onDestinationSelected: onSelected,
                    destinations: destinations,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
