import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../data/db_helper.dart';

/// Écran du procès-verbal — route '/pv', argument attendu : reunionId (int)
class PvScreen extends StatefulWidget {
  const PvScreen({super.key});

  @override
  State<PvScreen> createState() => _PvScreenState();
}

class _PvScreenState extends State<PvScreen> {
  int? _reunionId;
  Map<String, dynamic>? _reunion;
  List<Map<String, dynamic>> _participants = [];
  List<Map<String, dynamic>> _interventions = [];
  bool _chargement = true;
  String? _erreur;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_reunionId == null) {
      final args = ModalRoute.of(context)?.settings.arguments;
      if (args is int) {
        _reunionId = args;
        _charger();
      } else {
        setState(() {
          _chargement = false;
          _erreur = 'Identifiant de réunion manquant';
        });
      }
    }
  }

  Future<void> _charger() async {
    if (_reunionId == null) return;

    final reunion = await DbHelper().getReunion(_reunionId!);
    final participants = await DbHelper().listerParticipants(_reunionId!);
    final interventions = await DbHelper().listerInterventionsAvecParticipant(
      _reunionId!,
    );

    if (!mounted) return;
    setState(() {
      _reunion = reunion;
      _participants = participants;
      _interventions = interventions;
      _chargement = false;
      _erreur = reunion == null ? 'Réunion introuvable' : null;
    });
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
        appBar: AppBar(title: const Text('Procès-verbal')),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    if (_erreur != null || _reunion == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Procès-verbal')),
        body: Center(child: Text(_erreur ?? 'Erreur inconnue')),
      );
    }

    final reunion = _reunion!;
    final resume = ((reunion['pv_resume'] as String?) ?? '').trim();
    final contenu = ((reunion['pv_contenu'] as String?) ?? '').trim();
    final textePv = contenu.isNotEmpty
        ? contenu
        : 'Aucun contenu de PV n’a été généré.';

    return Scaffold(
      appBar: AppBar(title: const Text('Procès-verbal')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      reunion['titre'] as String? ?? 'Réunion',
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Date : ${_formaterDate(reunion['date_reunion'] as String?)}',
                    ),
                    if ((reunion['lieu'] as String?)?.isNotEmpty == true)
                      Text('Lieu : ${reunion['lieu']}'),
                    Text(
                      'Statut : ${reunion['statut'] == 'terminée' ? 'Terminée' : 'En cours'}',
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'Résumé',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.green.shade50,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.green.shade200),
              ),
              child: Text(
                resume.isNotEmpty ? resume : 'Aucun résumé disponible.',
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'Contenu du PV',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.grey.shade300),
              ),
              child: Text(textePv),
            ),
            const SizedBox(height: 16),
            const Text(
              'Présents',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            if (_participants.isEmpty)
              const Text('Aucun présent enregistré.')
            else
              ..._participants.map((participant) {
                final prenom = participant['prenom'] as String? ?? '';
                final nom = participant['nom'] as String? ?? '';
                final fonction = participant['fonction'] as String? ?? '';
                return Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Text(
                    '- $prenom $nom${fonction.isEmpty ? '' : ' ($fonction)'}',
                  ),
                );
              }),
            const SizedBox(height: 16),
            const Text(
              'Déroulé des interventions',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            if (_interventions.isEmpty)
              const Text('Aucune intervention enregistrée.')
            else
              ..._interventions.map((intervention) {
                final auteur =
                    '${intervention['prenom'] ?? ''} ${intervention['nom'] ?? ''}'
                        .trim();
                return Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Text('- $auteur : ${intervention['contenu'] ?? ''}'),
                );
              }),
          ],
        ),
      ),
    );
  }
}
