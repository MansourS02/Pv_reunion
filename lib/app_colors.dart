import 'package:flutter/material.dart';

/// Palette de couleurs de l'application PV de Réunion.
/// À importer dans tous les écrans qui ont besoin de couleurs spécifiques.
/// Le ThemeData dans main.dart applique automatiquement la majorité —
/// ces constantes servent pour les cas non couverts par le thème
/// (badges de statut, avatars, couleurs métier, etc.)
class AppColors {
  AppColors._(); // pas d'instanciation

  // ── Couleurs principales ──────────────────────────────────────────────
  /// Couleur primaire : vert forêt profond
  static const Color primary      = Color(0xFF1B5E20);
  /// Variante plus claire (survol, backgrounds subtils)
  static const Color primaryLight = Color(0xFF4CAF50);
  /// Pour le texte/icônes sur fond primaire (foncé)
  static const Color onPrimary    = Color(0xFFFFFFFF);

  // ── Couleurs secondaires ─────────────────────────────────────────────
  /// Accent doré/ambre (FAB, boutons d'action importants)
  static const Color secondary    = Color(0xFFF9A825);
  static const Color onSecondary  = Color(0xFF1A1A1A);

  // ── Surfaces & fond ──────────────────────────────────────────────────
  static const Color background   = Color(0xFFF5F5F0);
  static const Color surface      = Color(0xFFFFFFFF);
  static const Color onSurface    = Color(0xFF1A1A1A);

  // ── Statuts réunion ──────────────────────────────────────────────────
  /// Réunion en cours → vert clair
  static const Color statutEnCours        = Color(0xFF2E7D32);
  static const Color statutEnCoursBg      = Color(0xFFE8F5E9);
  /// Réunion terminée → bleu-gris
  static const Color statutTerminee       = Color(0xFF455A64);
  static const Color statutTermineeBg     = Color(0xFFECEFF1);

  // ── Éléments UI spécifiques ──────────────────────────────────────────
  static const Color avatarBg     = Color(0xFFC8E6C9); // fond initiale présent
  static const Color avatarFg     = Color(0xFF1B5E20); // texte initiale présent
  static const Color divider      = Color(0xFFDDDDD8);
  static const Color textSecond   = Color(0xFF757575);
  static const Color error        = Color(0xFFB71C1C);
}