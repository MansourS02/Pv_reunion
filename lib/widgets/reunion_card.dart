import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../app_colors.dart';

/// Carte affichant le résumé d'une réunion dans la liste de l'accueil.
///
/// - [reunion] : la Map issue de DbHelper().listerReunions()
/// - [onTap] : tap simple (ouvre la séance si en_cours, le PV si terminée)
/// - [onLongPress] : appui long (utilisé pour rouvrir la séance en lecture
///   seule sur une réunion déjà terminée). Peut être null.
class ReunionCard extends StatelessWidget {
  final Map<String, dynamic> reunion;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;

  const ReunionCard({
    super.key,
    required this.reunion,
    required this.onTap,
    this.onLongPress,
  });

  /// "2026-06-12" -> "12/06/2026". Ne nécessite pas l'init des locales intl.
  String _formaterDate(String? iso) {
    if (iso == null || iso.isEmpty) return '';
    try {
      final d = DateTime.parse(iso);
      return DateFormat('dd/MM/yyyy').format(d);
    } catch (_) {
      return iso;
    }
  }

  @override
  Widget build(BuildContext context) {
    final statut = (reunion['statut'] as String?) ?? 'en_cours';
    final enCours = statut == 'en_cours';
    final titre = (reunion['titre'] as String?) ?? '(sans titre)';
    final type = (reunion['type_reunion'] as String?) ?? '';
    final lieu = reunion['lieu'] as String?;
    final dateFormatee = _formaterDate(reunion['date_reunion'] as String?);

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      elevation: 1.5,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        onLongPress: onLongPress,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                titre,
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 6),
              Row(
                children: [
                  Icon(Icons.calendar_today, size: 14, color: Colors.grey.shade600),
                  const SizedBox(width: 6),
                  Text(
                    '$dateFormatee${type.isNotEmpty ? " · $type" : ""}',
                    style: TextStyle(fontSize: 13, color: Colors.grey.shade700),
                  ),
                ],
              ),
              if (lieu != null && lieu.isNotEmpty) ...[
                const SizedBox(height: 4),
                Row(
                  children: [
                    Icon(Icons.location_on, size: 14, color: Colors.grey.shade600),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        lieu,
                        style: TextStyle(fontSize: 13, color: Colors.grey.shade700),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ],
              const SizedBox(height: 10),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  _StatutBadge(statut: statut),
                  Icon(
                    enCours ? Icons.play_circle_fill : Icons.description,
                    color: enCours ? Colors.green : Colors.blueGrey,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Petit badge coloré : vert pour "en_cours", bleu/gris pour "terminée".
class _StatutBadge extends StatelessWidget {
  final String statut;

  const _StatutBadge({required this.statut});

  @override
  Widget build(BuildContext context) {
    final enCours = statut == 'en_cours';
final couleur     = enCours ? AppColors.statutEnCours    : AppColors.statutTerminee;
final couleurBg   = enCours ? AppColors.statutEnCoursBg  : AppColors.statutTermineeBg;    
final libelle = enCours ? 'en cours' : 'terminée';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: couleur,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: couleurBg),
      ),
      child: Text(
        libelle,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: Colors.white,
        ),
      ),
    );
  }
}