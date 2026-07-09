import 'package:shared_preferences/shared_preferences.dart';

/// Service pour gérer les préférences utilisateur (paramètres simples).
/// Toutes les méthodes sont statiques pour simplifier l'usage :
/// pas besoin d'instancier, on appelle directement PrefService.xxx(...).
class PrefService {
  // ── CLÉS (constantes pour éviter les fautes de frappe) ──
  static const _kSecretaireDefaut = "secretaire_defaut";
  static const _kAssociationNom = "association_nom";
  static const _kThemeSombre = "theme_sombre";
  static const _kTypeDefaut = "type_defaut";
  static const _kPremiereOuverture = "premiere_ouverture";

  // ── SECRÉTAIRE PAR DÉFAUT ──
  static Future<String?> getSecretaireDefaut() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_kSecretaireDefaut);
  }

  static Future<void> setSecretaireDefaut(String nom) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kSecretaireDefaut, nom);
  }

  // ── NOM DE L'ASSOCIATION (affiché sur le PV) ──
  static Future<String?> getAssociationNom() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_kAssociationNom);
  }

  static Future<void> setAssociationNom(String nom) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kAssociationNom, nom);
  }

  // ── THÈME (clair / sombre) ──
  /// false = thème clair (valeur par défaut si jamais réglé), true = sombre.
  static Future<bool> getThemeSombre() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_kThemeSombre) ?? false;
  }

  static Future<void> setThemeSombre(bool sombre) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_kThemeSombre, sombre);
  }

  // ── TYPE DE RÉUNION PAR DÉFAUT (pré-sélection du Dropdown) ──
  /// "Ordinaire" par défaut si jamais réglé.
  static Future<String> getTypeDefaut() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_kTypeDefaut) ?? "Ordinaire";
  }

  static Future<void> setTypeDefaut(String type) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kTypeDefaut, type);
  }

  // ── PREMIÈRE OUVERTURE DE L'APP ──
  /// true si c'est la première fois que l'app est lancée (valeur absente
  /// = jamais encore mise à false = première ouverture).
  static Future<bool> getPremiereOuverture() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_kPremiereOuverture) ?? true;
  }

  static Future<void> setPremiereOuverture(bool valeur) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_kPremiereOuverture, valeur);
  }

  // ── RÉINITIALISATION COMPLÈTE ──
  /// Supprime toutes les préférences enregistrées par l'app
  /// (utilisé par le bouton "Réinitialiser" de l'écran Paramètres).
  static Future<void> clearAll() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
  }
}