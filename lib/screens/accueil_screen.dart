import 'package:flutter/material.dart';
import '../data/db_helper.dart';
import '../widgets/reunion_card.dart';

/// Écran d'accueil — route '/'
/// Affiche la liste de toutes les réunions, triées par date décroissante.
class AccueilScreen extends StatefulWidget {
  const AccueilScreen({super.key});

  @override
  State<AccueilScreen> createState() => _AccueilScreenState();
}

class _AccueilScreenState extends State<AccueilScreen> {
  late Future<List<Map<String, dynamic>>> _futureReunions;

  @override
  void initState() {
    super.initState();
    _charger();
  }

  /// (Re)charge la liste des réunions depuis SQLite.
  /// On garde une référence au Future pour pouvoir l'attendre
  /// (utile pour le RefreshIndicator).
  Future<void> _charger() async {
    final nouvelleListe = DbHelper().listerReunions();
    setState(() => _futureReunions = nouvelleListe);
    await nouvelleListe;
  }

  Future<void> _ouvrirCreation() async {
    await Navigator.pushNamed(context, '/nouvelle');
    // Au retour (création faite ou annulée), on recharge la liste.
    _charger();
  }

  Future<void> _ouvrirReunion(Map<String, dynamic> reunion) async {
    final id = reunion['id'] as int;
    final statut = (reunion['statut'] as String?) ?? 'en_cours';

    if (statut == 'en_cours') {
      await Navigator.pushNamed(context, '/seance', arguments: id);
      await _charger(); // le statut a pu changer (réunion terminée) pendant la séance
    } else {
      await Navigator.pushNamed(context, '/pv', arguments: id);
      await _charger();
    }
  }

  /// Appui long sur une réunion terminée -> rouvre l'écran de séance.
  /// (SeanceScreen se mettra automatiquement en lecture seule car
  /// elle relit le statut "terminée" depuis la base.)
  void _rouvrirSeance(Map<String, dynamic> reunion) {
    final id = reunion['id'] as int;
    Navigator.pushNamed(context, '/seance', arguments: id);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('📋 Mes PV de Réunion'),
        actions: [
          IconButton(
            icon: const Icon(Icons.settings),
            tooltip: 'Paramètres',
            onPressed: () => Navigator.pushNamed(context, '/parametres'),
          ),
        ],
      ),
      body: FutureBuilder<List<Map<String, dynamic>>>(
        future: _futureReunions,
        builder: (context, snapshot) {
          // Chargement en cours
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          // Erreur (ex: problème SQLite)
          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  'Erreur de chargement : ${snapshot.error}',
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }

          final reunions = snapshot.data ?? [];

          // Cas "aucune réunion"
          if (reunions.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  'Aucune réunion.\nAppuyez sur + pour créer la première.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 16, color: Colors.grey.shade600),
                ),
              ),
            );
          }

          // Liste normale
          return RefreshIndicator(
            onRefresh: _charger,
            child: ListView.builder(
              padding: const EdgeInsets.only(top: 8, bottom: 96),
              itemCount: reunions.length,
              itemBuilder: (context, index) {
                final reunion = reunions[index];
                final terminee = reunion['statut'] == 'terminée';
                return ReunionCard(
                  reunion: reunion,
                  onTap: () => _ouvrirReunion(reunion),
                  onLongPress: terminee ? () => _rouvrirSeance(reunion) : null,
                );
              },
            ),
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _ouvrirCreation,
        tooltip: 'Nouvelle réunion',
        child: const Icon(Icons.add),
      ),
    );
  }
}
