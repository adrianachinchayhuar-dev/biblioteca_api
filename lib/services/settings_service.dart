import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Preferencias del usuario guardadas en SharedPreferences:
/// modo oscuro y meta anual de libros.
class SettingsService {
  SettingsService._();
  static final SettingsService instance = SettingsService._();

  static const _kOscuro = 'modo_oscuro';
  static const _kMeta = 'meta_anual';

  final ValueNotifier<ThemeMode> themeMode = ValueNotifier(ThemeMode.light);
  final ValueNotifier<int> metaAnual = ValueNotifier(12);

  Future<void> cargar() async {
    try {
      final p = await SharedPreferences.getInstance();
      themeMode.value =
          (p.getBool(_kOscuro) ?? false) ? ThemeMode.dark : ThemeMode.light;
      metaAnual.value = p.getInt(_kMeta) ?? 12;
    } catch (e) {
      debugPrint('Error al cargar preferencias: $e');
    }
  }

  Future<void> setOscuro(bool v) async {
    themeMode.value = v ? ThemeMode.dark : ThemeMode.light;
    try {
      final p = await SharedPreferences.getInstance();
      await p.setBool(_kOscuro, v);
    } catch (e) {
      debugPrint('Error al guardar modo oscuro: $e');
    }
  }

  Future<void> setMeta(int v) async {
    metaAnual.value = v;
    try {
      final p = await SharedPreferences.getInstance();
      await p.setInt(_kMeta, v);
    } catch (e) {
      debugPrint('Error al guardar meta: $e');
    }
  }
}
