import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AccentColorOption {
  final String id;
  final String name;
  final Color color;

  const AccentColorOption({
    required this.id,
    required this.name,
    required this.color,
  });
}

class ThemeService {
  static const _themeKey = 'appearance_theme_mode';
  static const _accentColorKey = 'appearance_accent_color_v1';
  static const onboardingCompletedKey = 'onboarding_completed_v1';

  static const Color defaultAccentColor = Color(0xFF14634A);

  static const List<AccentColorOption> accentColorOptions = [
    AccentColorOption(
      id: 'emerald',
      name: 'Esmeralda',
      color: Color(0xFF14634A),
    ),
    AccentColorOption(
      id: 'teal',
      name: 'Menta',
      color: Color(0xFF0D9488),
    ),
    AccentColorOption(
      id: 'ocean',
      name: 'Oceano',
      color: Color(0xFF1565C0),
    ),
    AccentColorOption(
      id: 'sky',
      name: 'Céu Azul',
      color: Color(0xFF0284C7),
    ),
    AccentColorOption(
      id: 'indigo',
      name: 'Índigo',
      color: Color(0xFF4F46E5),
    ),
    AccentColorOption(
      id: 'purple',
      name: 'Ametista',
      color: Color(0xFF7C3AED),
    ),
    AccentColorOption(
      id: 'rose',
      name: 'Framboesa',
      color: Color(0xFFE11D48),
    ),
    AccentColorOption(
      id: 'terracotta',
      name: 'Terracota',
      color: Color(0xFFC25E1A),
    ),
    AccentColorOption(
      id: 'amber',
      name: 'Âmbar',
      color: Color(0xFFD97706),
    ),
    AccentColorOption(
      id: 'slate',
      name: 'Ardósia',
      color: Color(0xFF475569),
    ),
  ];

  static final ValueNotifier<Color> accentColorNotifier =
      ValueNotifier<Color>(defaultAccentColor);

  static Future<ThemeMode> loadThemeMode() async {
    final prefs = await SharedPreferences.getInstance();
    final value = prefs.getString(_themeKey) ?? 'system';
    return switch (value) {
      'light' => ThemeMode.light,
      'dark' => ThemeMode.dark,
      _ => ThemeMode.system,
    };
  }

  static Future<void> setThemeMode(ThemeMode mode) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
        _themeKey,
        switch (mode) {
          ThemeMode.light => 'light',
          ThemeMode.dark => 'dark',
          _ => 'system',
        });
  }

  static Future<Color> loadAccentColor() async {
    final prefs = await SharedPreferences.getInstance();
    final value = prefs.getInt(_accentColorKey);
    final color = value != null ? Color(value) : defaultAccentColor;
    accentColorNotifier.value = color;
    return color;
  }

  static Future<void> setAccentColor(Color color) async {
    accentColorNotifier.value = color;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_accentColorKey, color.toARGB32());
  }

  static Future<bool> isOnboardingCompleted() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(onboardingCompletedKey) ?? false;
  }

  static Future<void> completeOnboarding() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(onboardingCompletedKey, true);
  }

  static ThemeData theme(Brightness brightness, {Color? accentColor}) {
    final activeColor = accentColor ?? accentColorNotifier.value;
    final light = brightness == Brightness.light;
    final isDefault = activeColor.toARGB32() == defaultAccentColor.toARGB32();

    final ColorScheme scheme = isDefault
        ? ColorScheme.fromSeed(
            seedColor: const Color(0xFF175B45),
            brightness: brightness,
            primary: light ? const Color(0xFF14634A) : const Color(0xFF8BE2BF),
            secondary: light ? const Color(0xFF8A641E) : const Color(0xFFF3C86A),
            tertiary: light ? const Color(0xFFB85C19) : const Color(0xFFFFB784),
          )
        : ColorScheme.fromSeed(
            seedColor: activeColor,
            brightness: brightness,
          );

    final border = BorderRadius.circular(20);
    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: isDefault
          ? (light ? const Color(0xFFEEF5F0) : const Color(0xFF0B1612))
          : (light
              ? Color.lerp(const Color(0xFFF8FAF9), scheme.primaryContainer, 0.08)!
              : Color.lerp(const Color(0xFF0C1014), scheme.primary, 0.04)!),
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        foregroundColor: scheme.onSurface,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        color: light
            ? Colors.white.withValues(alpha: 0.72)
            : (isDefault
                ? const Color(0xFF182A22).withValues(alpha: 0.68)
                : scheme.surfaceContainer.withValues(alpha: 0.68)),
        surfaceTintColor: Colors.transparent,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
          side: BorderSide(
            color: light
                ? Colors.white.withValues(alpha: 0.85)
                : Colors.white.withValues(alpha: 0.14),
            width: 1.2,
          ),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: light
            ? Colors.white.withValues(alpha: 0.92)
            : (isDefault
                ? const Color(0xFF16271F).withValues(alpha: 0.94)
                : scheme.surfaceContainerHigh.withValues(alpha: 0.94)),
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(28),
          side: BorderSide(
            color: light
                ? Colors.white
                : Colors.white.withValues(alpha: 0.16),
          ),
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: light
            ? Colors.white.withValues(alpha: 0.94)
            : (isDefault
                ? const Color(0xFF13221B).withValues(alpha: 0.95)
                : scheme.surfaceContainerHigh.withValues(alpha: 0.95)),
        surfaceTintColor: Colors.transparent,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        border: OutlineInputBorder(
          borderRadius: border,
          borderSide: BorderSide(
            color: light
                ? Colors.white.withValues(alpha: 0.9)
                : Colors.white.withValues(alpha: 0.16),
          ),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: border,
          borderSide: BorderSide(
            color: light
                ? Colors.white.withValues(alpha: 0.9)
                : Colors.white.withValues(alpha: 0.16),
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: border,
          borderSide: BorderSide(color: scheme.primary, width: 2),
        ),
        filled: true,
        fillColor: light
            ? Colors.white.withValues(alpha: 0.72)
            : (isDefault
                ? const Color(0xFF1A2C24).withValues(alpha: 0.65)
                : scheme.surfaceContainerHighest.withValues(alpha: 0.65)),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(44, 50),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(44, 50),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          side: BorderSide(
            color: scheme.primary.withValues(alpha: 0.45),
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: scheme.primary,
        foregroundColor: scheme.onPrimary,
        elevation: 6,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: Colors.transparent,
        indicatorColor: scheme.primaryContainer,
        height: 72,
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
      dividerTheme: DividerThemeData(
        color: scheme.outlineVariant.withValues(alpha: 0.45),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: light
            ? Colors.white.withValues(alpha: 0.65)
            : (isDefault
                ? const Color(0xFF1A2C24).withValues(alpha: 0.65)
                : scheme.surfaceContainerHighest.withValues(alpha: 0.65)),
        selectedColor: scheme.primaryContainer,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
        side: BorderSide(
          color: light
              ? Colors.white.withValues(alpha: 0.85)
              : Colors.white.withValues(alpha: 0.14),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      ),
    );
  }
}
