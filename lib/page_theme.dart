import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Theme for full-screen pages opened from the home screen, so they follow
/// the app's dark-mode toggle.
ThemeData pageTheme({required bool dark, required Color seed}) => ThemeData(
  colorSchemeSeed: seed,
  useMaterial3: true,
  brightness: dark ? Brightness.dark : Brightness.light,
  textTheme: GoogleFonts.outfitTextTheme(
    dark ? ThemeData.dark().textTheme : null,
  ),
);
