import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../data/db_helper.dart';
import '../widgets/ajout_participant.dart';
import '../widgets/widget_audio.dart';
import '../app_colors.dart';

/// Écran de séance — route '/seance', argument attendu : reunionId (int)
///
/// Étape 9 du guide : Zone 3 "nouvelle intervention" ajoutée — dropdown des
/// présents + widget audio + zone de transcription. Le bouton "Enregistrer"
/// sera branché sur ajouterIntervention() à l'étape 10.
class SeanceScreen extends StatefulWidget {
  const SeanceScreen({super.key});

  @override
  State<SeanceScreen> createState() => _SeanceScreenState();
}

class _SeanceScreenState extends State<SeanceScreen> {
  int? _reunionId;
  Map<String, dynamic>? _reunion;
  List<Map<String, dynamic>> _participants = [];
  bool _chargement = true;
  String? _erreur;

  // ── Zone 3 : nouvelle intervention ──
  int? _participantSelectionneId;
  final TextEditingController _contenuCtrl = TextEditingController();

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // On ne lit l'argument de route et on ne charge qu'une seule fois,
    // à la première construction de l'écran.
    if (_reunionId == null) {
      final args = ModalRoute.of(context)?.settings.arguments;
      if (args is int) {
        _reunionId = args;
        _charger();
      } else {
        setState(() {
          _chargement = false;
          _erreur = 'Identifiant de réunion invalide.';
        });
      }
    }
  }

  @override
  void dispose() {
    _contenuCtrl.dispose(); // N'oublie pas (chapitre 4 !)
    super.dispose();
  }

  /// Charge la réunion + ses participants en une fois.
  Future<void> _charger() async {
    final reunion = await DbHelper().getReunion(_reunionId!);

    if (reunion == null) {
      if (!mounted) return;
      setState(() {
        _chargement = false;
        _erreur = 'Réunion introuvable.';
      });
      return;
    }

    final participants = await DbHelper().listerParticipants(_reunionId!);

    if (!mounted) return;
    setState(() {
      _reunion = reunion;
      _participants = participants;
      _chargement = false;
      _erreur = null;
    });
  }

  /// Recharge uniquement la liste des participants (plus léger que tout
  /// recharger après chaque ajout).
  Future<void> _rechargerParticipants() async {
    final liste = await DbHelper().listerParticipants(_reunionId!);
    if (!mounted) return;
    setState(() => _participants = liste);
  }

  Future<void> _ajouterParticipant(
    String nom,
    String prenom,
    String? fonction,
  ) async {
    await DbHelper().ajouterParticipant(_reunionId!, nom, prenom, fonction);
    await _rechargerParticipants();
  }

  String _nettoyerTexte(String? texte) {
    final nettoye = (texte ?? '').replaceAll(RegExp(r'\s+'), ' ').trim();
    if (nettoye.length <= 120) return nettoye;
    return '${nettoye.substring(0, 117)}...';
  }

  String _genererResume(List<Map<String, dynamic>> interventions) {
    if (interventions.isEmpty) {
      return 'Aucune intervention enregistrée pendant la séance.';
    }

    final points = interventions
        .take(3)
        .map((intervention) {
          final auteur =
              '${intervention['prenom'] ?? ''} ${intervention['nom'] ?? ''}'
                  .trim();
          final contenu = _nettoyerTexte(intervention['contenu'] as String?);
          return '$auteur : $contenu';
        })
        .join(' | ');

    return 'Points principaux : $points';
  }

  String _genererPvContenu(
    Map<String, dynamic> reunion,
    List<Map<String, dynamic>> participants,
    List<Map<String, dynamic>> interventions,
  ) {
    final present = participants.isEmpty
        ? 'Aucun présent enregistré.'
        : participants
              .map((participant) {
                final prenom = participant['prenom'] as String? ?? '';
                final nom = participant['nom'] as String? ?? '';
                final fonction = participant['fonction'] as String? ?? '';
                return '- $prenom $nom${fonction.isEmpty ? '' : ' ($fonction)'}';
              })
              .join('\n');

    final deroulement = interventions.isEmpty
        ? 'Aucune intervention enregistrée.'
        : interventions
              .map((intervention) {
                final auteur =
                    '${intervention['prenom'] ?? ''} ${intervention['nom'] ?? ''}'
                        .trim();
                return '- $auteur : ${intervention['contenu'] ?? ''}';
              })
              .join('\n');

    return '''PROCÈS-VERBAL
Réunion : ${reunion['titre'] ?? 'Réunion'}
Date : ${reunion['date_reunion'] ?? ''}
Lieu : ${reunion['lieu'] ?? 'Non renseigné'}

Présents :
$present

Résumé :
${_genererResume(interventions)}

Déroulé :
$deroulement
''';
  }

  Future<void> _terminerReunion() async {
    if (_reunionId == null) return;

    final confirmer = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Terminer la réunion'),
        content: const Text(
          'Voulez-vous vraiment mettre fin à cette réunion ?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Annuler'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Oui, terminer'),
          ),
        ],
      ),
    );

    if (confirmer != true) return;

    final reunion = _reunion!;
    final participants = await DbHelper().listerParticipants(_reunionId!);
    final interventions = await DbHelper().listerInterventionsAvecParticipant(
      _reunionId!,
    );
    final pvResume = _genererResume(interventions);
    final pvContenu = _genererPvContenu(reunion, participants, interventions);

    await DbHelper().finaliserReunion(_reunionId!, pvResume, pvContenu);

    if (!mounted) return;
    setState(() {
      _reunion = {
        ...reunion,
        'statut': 'terminée',
        'pv_resume': pvResume,
        'pv_contenu': pvContenu,
      };
    });

    if (!mounted) return;
    Navigator.of(context).pushReplacementNamed('/pv', arguments: _reunionId!);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Le PV a été généré et la réunion est terminée.'),
      ),
    );
  }

  String _formaterDate(String? iso) {
    if (iso == null || iso.isEmpty) return '';
    try {
      return DateFormat('dd/MM/yyyy').format(DateTime.parse(iso));
    } catch (_) {
      return iso;
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_chargement) {
      return Scaffold(
        appBar: AppBar(title: const Text('Séance')),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    if (_erreur != null || _reunion == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Séance')),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text(
              _erreur ?? 'Erreur inconnue',
              textAlign: TextAlign.center,
            ),
          ),
        ),
      );
    }

    final reunion = _reunion!;
    final statut = (reunion['statut'] as String?) ?? 'en_cours';
    final terminee = statut == 'terminée';

    return Scaffold(
      appBar: AppBar(
        title: Text(reunion['titre'] as String? ?? ''),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: Center(child: _StatutChip(statut: statut)),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.only(bottom: 32),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Zone 1 : header info ──
            Padding(
              padding: const EdgeInsets.all(16),
              child: Wrap(
                spacing: 16,
                runSpacing: 8,
                children: [
                  _InfoLigne(
                    icone: Icons.calendar_today,
                    texte: _formaterDate(reunion['date_reunion'] as String?),
                  ),
                  if ((reunion['heure_debut'] as String?)?.isNotEmpty == true)
                    _InfoLigne(
                      icone: Icons.access_time,
                      texte: reunion['heure_debut'] as String,
                    ),
                  if ((reunion['lieu'] as String?)?.isNotEmpty == true)
                    _InfoLigne(
                      icone: Icons.location_on,
                      texte: reunion['lieu'] as String,
                    ),
                ],
              ),
            ),
            const Divider(height: 1),

            if (!terminee)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                child: SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: _terminerReunion,
                    icon: const Icon(Icons.flag),
                    label: const Text('Mettre fin à la réunion'),
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.secondary,
                      foregroundColor: AppColors.onSecondary,
                    ),
                  ),
                ),
              ),

            // ── Zone 2 : présents ──
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
              child: Text(
                'PRÉSENTS (${_participants.length})',
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  letterSpacing: 0.5,
                ),
              ),
            ),

            if (_participants.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: Text(
                  'Aucun présent enregistré pour l\'instant.',
                  style: TextStyle(color: Colors.grey),
                ),
              )
            else
              Column(
                children: _participants
                    .map((p) => _LignePresent(participant: p))
                    .toList(),
              ),

            // Mini-formulaire d'ajout — masqué si la réunion est terminée
            if (!terminee) ...[
              const Padding(
                padding: EdgeInsets.fromLTRB(16, 12, 16, 4),
                child: Text(
                  'Ajouter un présent',
                  style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: AjoutParticipant(onAjouter: _ajouterParticipant),
              ),
            ],

            const Divider(height: 32),

            // ── Zone 3 : nouvelle intervention ──
            // Masquée si la réunion est terminée (on ne peut plus dicter).
            if (!terminee) ...[
              const Padding(
                padding: EdgeInsets.fromLTRB(16, 0, 16, 8),
                child: Text(
                  'NOUVELLE INTERVENTION',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    letterSpacing: 0.5,
                  ),
                ),
              ),

              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: _participants.isEmpty
                    // Pas de présent enregistré -> pas de dropdown possible
                    ? Text(
                        "Ajoute d'abord un présent ci-dessus pour pouvoir "
                        "lui attribuer une intervention.",
                        style: TextStyle(color: Colors.grey.shade600),
                      )
                    : DropdownButtonFormField<int>(
                        initialValue: _participantSelectionneId,
                        decoration: const InputDecoration(
                          labelText: 'Qui prend la parole ?',
                          border: OutlineInputBorder(),
                          isDense: true,
                        ),
                        items: _participants
                            .map(
                              (p) => DropdownMenuItem<int>(
                                value: p['id'] as int,
                                child: Text('${p['prenom']} ${p['nom']}'),
                              ),
                            )
                            .toList(),
                        onChanged: (val) =>
                            setState(() => _participantSelectionneId = val),
                      ),
              ),

              const SizedBox(height: 12),

              // 👇 Le widget audio fourni — on lui passe juste le controller
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: WidgetAudio(controller: _contenuCtrl),
              ),

              const SizedBox(height: 12),

              // 👇 Le textarea, lié au même controller que le widget audio
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: TextField(
                  controller: _contenuCtrl,
                  maxLines: 5,
                  decoration: const InputDecoration(
                    labelText: 'Transcription',
                    hintText:
                        'Le texte dicté apparaîtra ici — corrige-le si besoin',
                    border: OutlineInputBorder(),
                    alignLabelWithHint: true,
                  ),
                ),
              ),

              const SizedBox(height: 8),
              // Le bouton "Enregistrer l'intervention" arrive à l'étape 10,
              // une fois ajouterIntervention() branché.
            ],

            const Divider(height: 32),

            // ── Zone 4 : déroulé ──
            // Arrive à l'étape 11 du guide (JOIN interventions + participants).
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 16, vertical: 24),
              child: Center(
                child: Text(
                  'Déroulé des interventions à venir.',
                  style: TextStyle(color: Colors.grey),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Une ligne de la liste des présents : initiale + nom complet + fonction.
class _LignePresent extends StatelessWidget {
  final Map<String, dynamic> participant;

  const _LignePresent({required this.participant});

  @override
  Widget build(BuildContext context) {
    final nom = (participant['nom'] as String?) ?? '';
    final prenom = (participant['prenom'] as String?) ?? '';
    final fonction = participant['fonction'] as String?;
    final initiale = prenom.isNotEmpty ? prenom[0].toUpperCase() : '?';

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: Row(
        children: [
          CircleAvatar(
            radius: 14,
            backgroundColor: AppColors.avatarBg,
            child: Text(initiale, style: TextStyle(color: AppColors.avatarFg)),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text.rich(
              TextSpan(
                children: [
                  TextSpan(
                    text: '$prenom $nom',
                    style: const TextStyle(fontWeight: FontWeight.w500),
                  ),
                  if (fonction != null && fonction.isNotEmpty)
                    TextSpan(
                      text: ' · $fonction',
                      style: TextStyle(color: Colors.grey.shade600),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Petite ligne d'info avec icône (date, heure, lieu) dans le header.
class _InfoLigne extends StatelessWidget {
  final IconData icone;
  final String texte;

  const _InfoLigne({required this.icone, required this.texte});

  @override
  Widget build(BuildContext context) {
    if (texte.isEmpty) return const SizedBox.shrink();
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icone, size: 16, color: Colors.grey.shade700),
        const SizedBox(width: 6),
        Text(texte, style: TextStyle(color: Colors.grey.shade800)),
      ],
    );
  }
}

/// Badge de statut affiché dans l'AppBar ("en cours" / "terminée").
class _StatutChip extends StatelessWidget {
  final String statut;

  const _StatutChip({required this.statut});

  @override
  Widget build(BuildContext context) {
    final enCours = statut == 'en_cours';
    final couleur = enCours
        ? AppColors.statutEnCours
        : AppColors.statutTerminee;
    final couleurBg = enCours
        ? AppColors.statutEnCoursBg
        : AppColors.statutTermineeBg;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: couleurBg,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: couleur),
      ),
      child: Text(
        enCours ? '🟢 en cours' : '🔵 terminée',
        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
      ),
    );
  }
}
