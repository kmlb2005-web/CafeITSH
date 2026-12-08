import 'package:flutter/material.dart';

class TemaCafeteria {
  static const Color azulMarino = Color(0xFF0B1F44);
  static const Color azulSuave = azulMarino;
  static const Color naranja = Color(0xFFFF7A1A);
  static const Color blanco = Color(0xFFFFFFFF);
  static const Color fondo = Color(0xFFF6F8FC);
  static const Color textoSuave = Color(0xFF7A859A);
  static const Color acento = Color(0xFFFDF0E5);
  static const Color borde = Color(0xFFE6EAF2);
  static const Color exito = Color(0xFF2E7D6B);
  static const Color error = Color(0xFFC0392B);

  // Identidad del módulo Caja (spec 015): azul profundo propio, distinto del
  // azul marino general, con una variante suave para fondos e insignias.
  static const Color azulCaja = Color(0xFF123A66);
  static const Color azulCajaSuave = Color(0xFFE9EFF7);

  // Sombras discretas compartidas (spec 016): tarjetas elevadas y barras
  // fijas que se separan del fondo sin saturar la pantalla.
  static const List<BoxShadow> sombraTarjeta = <BoxShadow>[
    BoxShadow(color: Color(0x140B1F44), blurRadius: 18, offset: Offset(0, 6)),
  ];
  static const List<BoxShadow> sombraBarra = <BoxShadow>[
    BoxShadow(color: Color(0x0F0B1F44), blurRadius: 14, offset: Offset(0, -4)),
  ];

  static const double radioTarjeta = 20;
  static const double radioControl = 14;
  static const double radioMediano = 18;
  static const double radioPequeno = 12;

  // Escala tipográfica compartida por las pantallas (spec 014, D1).
  static const double textoMicro = 11;
  static const double textoEtiqueta = 12;
  static const double textoAyuda = 13;
  static const double textoCuerpo = 14;
  static const double textoBoton = 15;
  static const double textoSubtitulo = 16;
  static const double textoTitulo = 17;
  static const double textoTituloMediano = 18;
  static const double textoEncabezado = 20;
  static const double textoTituloGrande = 22;
  static const double textoDestacado = 28;
  static const double textoHero = 38;

  static ThemeData tema() {
    final esquema = ColorScheme.fromSeed(
      seedColor: azulMarino,
      primary: azulMarino,
      secondary: naranja,
      tertiary: acento,
      surface: blanco,
      error: error,
    );

    final base = ThemeData(
      useMaterial3: true,
      colorScheme: esquema,
      scaffoldBackgroundColor: fondo,
      iconTheme: const IconThemeData(color: azulMarino),
      appBarTheme: const AppBarTheme(
        backgroundColor: azulMarino,
        foregroundColor: blanco,
        surfaceTintColor: azulMarino,
        centerTitle: false,
        elevation: 0,
        titleTextStyle: TextStyle(
          color: blanco,
          fontSize: 20,
          fontWeight: FontWeight.w700,
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: blanco,
        surfaceTintColor: blanco,
        indicatorColor: acento,
        elevation: 2,
        iconTheme: WidgetStateProperty.resolveWith<IconThemeData?>((
          Set<WidgetState> estados,
        ) {
          return IconThemeData(
            color: estados.contains(WidgetState.selected)
                ? naranja
                : textoSuave,
            size: 24,
          );
        }),
        labelTextStyle: WidgetStateProperty.resolveWith<TextStyle?>((
          Set<WidgetState> estados,
        ) {
          final seleccionado = estados.contains(WidgetState.selected);
          return TextStyle(
            color: seleccionado ? naranja : textoSuave,
            fontSize: 12,
            fontWeight: seleccionado ? FontWeight.w700 : FontWeight.w500,
          );
        }),
      ),
      navigationRailTheme: NavigationRailThemeData(
        backgroundColor: blanco,
        indicatorColor: acento,
        elevation: 1,
        selectedIconTheme: const IconThemeData(color: naranja, size: 26),
        unselectedIconTheme: const IconThemeData(color: textoSuave, size: 24),
        selectedLabelTextStyle: const TextStyle(
          color: naranja,
          fontSize: 13,
          fontWeight: FontWeight.w700,
        ),
        unselectedLabelTextStyle: const TextStyle(
          color: textoSuave,
          fontSize: 12,
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: naranja,
          foregroundColor: blanco,
          disabledBackgroundColor: borde,
          disabledForegroundColor: textoSuave,
          minimumSize: const Size.fromHeight(52),
          elevation: 2,
          shadowColor: Color(0x1A0B1F44),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(radioControl),
          ),
          textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: azulMarino,
          minimumSize: const Size.fromHeight(48),
          side: const BorderSide(color: azulMarino),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(radioControl),
          ),
          textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(foregroundColor: naranja),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: blanco,
        hintStyle: const TextStyle(color: textoSuave),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radioControl),
          borderSide: const BorderSide(color: borde),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radioControl),
          borderSide: const BorderSide(color: borde),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radioControl),
          borderSide: const BorderSide(color: azulMarino, width: 2),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radioControl),
          borderSide: const BorderSide(color: error),
        ),
      ),
      cardTheme: CardThemeData(
        color: blanco,
        surfaceTintColor: blanco,
        elevation: 3,
        shadowColor: Color(0x1A0B1F44),
        margin: const EdgeInsets.only(bottom: 12),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radioTarjeta),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: acento,
        selectedColor: naranja,
        side: const BorderSide(color: borde),
        labelStyle: const TextStyle(color: azulMarino),
        secondaryLabelStyle: const TextStyle(color: blanco),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: blanco,
        surfaceTintColor: blanco,
        elevation: 6,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radioTarjeta),
        ),
        titleTextStyle: const TextStyle(
          color: azulMarino,
          fontSize: 20,
          fontWeight: FontWeight.w700,
        ),
      ),
      tabBarTheme: const TabBarThemeData(
        labelColor: naranja,
        unselectedLabelColor: textoSuave,
        indicatorColor: naranja,
        labelStyle: TextStyle(fontWeight: FontWeight.w700),
        unselectedLabelStyle: TextStyle(fontWeight: FontWeight.w500),
      ),
      listTileTheme: const ListTileThemeData(
        iconColor: azulMarino,
        titleTextStyle: TextStyle(
          color: azulMarino,
          fontSize: 15,
          fontWeight: FontWeight.w600,
        ),
        subtitleTextStyle: TextStyle(color: textoSuave, fontSize: 13),
      ),
    );

    return base.copyWith(
      textTheme: base.textTheme.copyWith(
        displaySmall: const TextStyle(
          color: azulMarino,
          fontSize: 32,
          fontWeight: FontWeight.w800,
        ),
        headlineSmall: const TextStyle(
          color: azulMarino,
          fontSize: 26,
          fontWeight: FontWeight.w800,
        ),
        titleLarge: const TextStyle(
          color: azulMarino,
          fontSize: 22,
          fontWeight: FontWeight.w700,
        ),
        titleMedium: const TextStyle(
          color: azulMarino,
          fontSize: 17,
          fontWeight: FontWeight.w700,
        ),
        bodyLarge: const TextStyle(color: azulMarino, fontSize: 16),
        bodyMedium: const TextStyle(color: azulMarino, fontSize: 14),
        bodySmall: const TextStyle(color: textoSuave, fontSize: 12),
        labelLarge: const TextStyle(
          color: azulMarino,
          fontSize: 15,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
