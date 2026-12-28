
import 'package:material_ui/material_ui.dart';
import 'package:google_fonts/google_fonts.dart';

/// Colores de la colección `Color` del diseño (modos Claro y Oscuro).
@immutable
class Paleta extends ThemeExtension<Paleta> {
  const Paleta({
    required this.fondo,
    required this.superficie,
    required this.superficieAlta,
    required this.superficiePresionada,
    required this.texto,
    required this.textoSuave,
    required this.borde,
    required this.oro,
    required this.oroPresionado,
    required this.sobreOro,
    required this.oroSuave,
    required this.sobreOroSuave,
    required this.victoria,
    required this.victoriaSuave,
    required this.derrota,
    required this.derrotaSuave,
    required this.aviso,
    required this.avisoSuave,
    required this.info,
    required this.infoSuave,
    required this.graficos,
  });

  final Color fondo, superficie, superficieAlta, superficiePresionada, texto, textoSuave, borde;
  final Color oro, oroPresionado, sobreOro, oroSuave, sobreOroSuave;
  final Color victoria, victoriaSuave, derrota, derrotaSuave, aviso, avisoSuave, info, infoSuave;
  final List<Color> graficos;

  static const claro = Paleta(
    fondo: Color(0xFFF5EFE3),
    superficie: Color(0xFFFFFBF4),
    superficieAlta: Color(0xFFFFFFFF),
    superficiePresionada: Color(0xFFEDE3D0),
    texto: Color(0xFF2A2218),
    textoSuave: Color(0xFF6F624E),
    borde: Color(0xFFE4D8C2),
    oro: Color(0xFF8A5E0C),
    oroPresionado: Color(0xFF704C08),
    sobreOro: Color(0xFFFFF9EC),
    oroSuave: Color(0xFFF6E4B4),
    sobreOroSuave: Color(0xFF4A3405),
    victoria: Color(0xFF2F7140),
    victoriaSuave: Color(0xFFDCEFD9),
    derrota: Color(0xFFAE3429),
    derrotaSuave: Color(0xFFF7DCD6),
    aviso: Color(0xFF955A06),
    avisoSuave: Color(0xFFFBE9C9),
    info: Color(0xFF3F6389),
    infoSuave: Color(0xFFDCE7F3),
    graficos: [Color(0xFFB07F1A), Color(0xFF3F6389), Color(0xFF2F7140), Color(0xFFA2482F), Color(0xFF6A4C9C)],
  );

  static const oscuro = Paleta(
    fondo: Color(0xFF14120E),
    superficie: Color(0xFF1E1B16),
    superficieAlta: Color(0xFF29251F),
    superficiePresionada: Color(0xFF36312A),
    texto: Color(0xFFF2EBDD),
    textoSuave: Color(0xFFB0A590),
    borde: Color(0xFF3A342B),
    oro: Color(0xFFE8B84A),
    oroPresionado: Color(0xFFF2CB70),
    sobreOro: Color(0xFF1D1606),
    oroSuave: Color(0xFF46381A),
    sobreOroSuave: Color(0xFFF6E4B4),
    victoria: Color(0xFF7CCB8C),
    victoriaSuave: Color(0xFF1F3523),
    derrota: Color(0xFFF2897C),
    derrotaSuave: Color(0xFF3E201C),
    aviso: Color(0xFFF0B35A),
    avisoSuave: Color(0xFF3F2E12),
    info: Color(0xFF94B6DB),
    infoSuave: Color(0xFF1E2A38),
    graficos: [Color(0xFFE8B84A), Color(0xFF94B6DB), Color(0xFF7CCB8C), Color(0xFFEE9A7E), Color(0xFFC3A8EE)],
  );

  @override
  Paleta copyWith() => this;

  @override
  Paleta lerp(ThemeExtension<Paleta>? other, double t) => t < 0.5 ? this : (other as Paleta? ?? this);
}

/// Estilos de texto del diseño que no tienen lugar en el TextTheme de Material.
class Estilos {
  static const _tabular = [FontFeature.tabularFigures()];

  static TextStyle hero(Color c) =>
      GoogleFonts.rubik(fontSize: 44, height: 48 / 44, fontWeight: FontWeight.w600, color: c, fontFeatures: _tabular);
  static TextStyle numL(Color c) =>
      GoogleFonts.rubik(fontSize: 20, height: 1.2, fontWeight: FontWeight.w600, color: c, fontFeatures: _tabular);
  static TextStyle num(Color c) =>
      GoogleFonts.rubik(fontSize: 15, height: 1.3, fontWeight: FontWeight.w500, color: c, fontFeatures: _tabular);
  static TextStyle over(Color c) => GoogleFonts.figtree(
      fontSize: 11, height: 14 / 11, fontWeight: FontWeight.w700, letterSpacing: 0.8, color: c);
}

extension TemaContexto on BuildContext {
  Paleta get pal => Theme.of(this).extension<Paleta>()!;
  TextTheme get txt => Theme.of(this).textTheme;
}

ThemeData construirTema(Brightness brillo) {
  final p = brillo == Brightness.light ? Paleta.claro : Paleta.oscuro;
  final esquema = ColorScheme(
    brightness: brillo,
    primary: p.oro,
    onPrimary: p.sobreOro,
    primaryContainer: p.oroSuave,
    onPrimaryContainer: p.sobreOroSuave,
    secondary: p.oro,
    onSecondary: p.sobreOro,
    secondaryContainer: p.oroSuave,
    onSecondaryContainer: p.sobreOroSuave,
    error: p.derrota,
    onError: p.sobreOro,
    surface: p.superficie,
    onSurface: p.texto,
    onSurfaceVariant: p.textoSuave,
    surfaceContainerLowest: p.fondo,
    surfaceContainerLow: p.superficie,
    surfaceContainer: p.superficie,
    surfaceContainerHigh: p.superficieAlta,
    surfaceContainerHighest: p.superficiePresionada,
    outline: p.borde,
    outlineVariant: p.borde,
  );

  TextStyle rubik(double t, double l, FontWeight w) =>
      GoogleFonts.rubik(fontSize: t, height: l / t, fontWeight: w, color: p.texto);
  TextStyle figtree(double t, double l, FontWeight w, [Color? c]) =>
      GoogleFonts.figtree(fontSize: t, height: l / t, fontWeight: w, color: c ?? p.texto);

  final texto = TextTheme(
    displaySmall: Estilos.hero(p.texto),
    headlineMedium: rubik(28, 34, FontWeight.w600),
    titleLarge: rubik(22, 28, FontWeight.w600),
    titleMedium: rubik(18, 24, FontWeight.w500),
    bodyLarge: figtree(15, 21, FontWeight.w400),
    labelLarge: figtree(15, 21, FontWeight.w600),
    bodyMedium: figtree(13, 18, FontWeight.w400, p.textoSuave),
    labelMedium: figtree(13, 18, FontWeight.w600),
    labelSmall: figtree(12, 16, FontWeight.w500, p.textoSuave),
  );

  const pildora = StadiumBorder();
  return ThemeData(
    useMaterial3: true,
    brightness: brillo,
    colorScheme: esquema,
    scaffoldBackgroundColor: p.fondo,
    textTheme: texto,
    extensions: [p],
    dividerTheme: DividerThemeData(color: p.borde, thickness: 1, space: 1),
    appBarTheme: AppBarTheme(
      backgroundColor: p.fondo,
      foregroundColor: p.texto,
      surfaceTintColor: Colors.transparent,
      titleTextStyle: texto.titleLarge,
    ),
    cardTheme: CardThemeData(
      color: p.superficie,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: p.superficie,
      indicatorColor: p.oroSuave,
      surfaceTintColor: Colors.transparent,
      labelTextStyle: WidgetStatePropertyAll(texto.labelSmall!.copyWith(color: p.texto)),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(shape: pildora, minimumSize: const Size(0, 48), textStyle: texto.labelLarge),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
          shape: pildora, minimumSize: const Size(0, 48), side: BorderSide(color: p.borde), textStyle: texto.labelLarge),
    ),
    textButtonTheme: TextButtonThemeData(style: TextButton.styleFrom(shape: pildora, textStyle: texto.labelLarge)),
    chipTheme: ChipThemeData(
      shape: pildora,
      side: BorderSide(color: p.borde),
      backgroundColor: p.superficie,
      selectedColor: p.oroSuave,
      labelStyle: texto.labelMedium,
      showCheckmark: true,
      checkmarkColor: p.sobreOroSuave,
    ),
    segmentedButtonTheme: SegmentedButtonThemeData(
      style: SegmentedButton.styleFrom(
        backgroundColor: p.superficie,
        selectedBackgroundColor: p.oroSuave,
        selectedForegroundColor: p.sobreOroSuave,
        side: BorderSide(color: p.borde),
        textStyle: texto.labelMedium,
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: p.superficieAlta,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: p.borde)),
      enabledBorder:
          OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: p.borde)),
    ),
    progressIndicatorTheme: ProgressIndicatorThemeData(color: p.oro, linearTrackColor: p.borde),
    snackBarTheme: SnackBarThemeData(behavior: SnackBarBehavior.floating, backgroundColor: p.texto),
  );
}
