import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

import 'ui/effects.dart';

/// Theme for full-screen pages opened from the home screen, so they follow
/// the app's dark-mode toggle. Scaffolds and app bars are transparent so the
/// [PageShell] aurora shows through.
ThemeData pageTheme({required bool dark, required Color seed}) => ThemeData(
  colorSchemeSeed: seed,
  useMaterial3: true,
  brightness: dark ? Brightness.dark : Brightness.light,
  scaffoldBackgroundColor: Colors.transparent,
  appBarTheme: AppBarTheme(
    // Dark status-bar icons on light pages and vice versa.
    systemOverlayStyle: dark
        ? SystemUiOverlayStyle.light
        : SystemUiOverlayStyle.dark,
    backgroundColor: Colors.transparent,
    surfaceTintColor: Colors.transparent,
    scrolledUnderElevation: 0,
    elevation: 0,
  ),
  textTheme: GoogleFonts.outfitTextTheme(
    dark ? ThemeData.dark().textTheme : null,
  ),
);

/// Applies [pageTheme] and draws the drifting aurora behind [child], so
/// every inner page matches the home screen.
class PageShell extends StatelessWidget {
  final bool dark;
  final Color seed;
  final Widget child;

  const PageShell({
    super.key,
    required this.dark,
    required this.seed,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: pageTheme(dark: dark, seed: seed),
      child: Stack(
        children: [
          Positioned.fill(child: AuroraBackground(dark: dark)),
          child,
        ],
      ),
    );
  }
}
