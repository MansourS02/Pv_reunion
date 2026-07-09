import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../data/db_helper.dart';
import '../data/prefs_service.dart';

/// Écran de création d'une réunion — route '/nouvelle'
class NouvelleReunionScreen extends StatefulWidget {
  const NouvelleReunionScreen({super.key});

  @override
  State<NouvelleReunionScreen> createState() => _NouvelleReunionScreenState();
}

class _NouvelleReunionScreenState extends State<NouvelleReunionScreen> {
  final _formKey = GlobalKey<FormState>();

  // Contrôleurs texte — pensez à TOUS les disposer (chapitre 4 !)
  final _titreCtrl = TextEditingController();
  final _lieuCtrl = TextEditingController();
  final _ordreDuJourCtrl = TextEditingController();
  final _presidentCtrl = TextEditingController();
  final _secretaireCtrl = TextEditingController();

  DateTime? _date;
  TimeOfDay? _heure;
  String _type = 'Ordinaire';
  bool _enEnvoi = false;

  @override
  void initState() {
    super.initState();
    _preremplirSecretaire();
  }

  /// Astuce UX du cours : le secrétaire est souvent la même personne.
  /// On va chercher la dernière valeur connue dans SharedPreferences.
  Future<void> _preremplirSecretaire() async {
    final nom = await PrefService.getSecretaireDefaut();
    if (nom != null && nom.isNotEmpty && mounted) {
      setState(() => _secretaireCtrl.text = nom);
    }
  }

  @override
  void dispose() {
    _titreCtrl.dispose();
    _lieuCtrl.dispose();
    _ordreDuJourCtrl.dispose();
    _presidentCtrl.dispose();
    _secretaireCtrl.dispose();
    super.dispose();
  }

  Future<void> _choisirDate(FormFieldState<DateTime> state) async {
    final maintenant = DateTime.now();
    final choisie = await showDatePicker(
      context: context,
      initialDate: _date ?? maintenant,
      firstDate: DateTime(maintenant.year - 2),
      lastDate: DateTime(maintenant.year + 2),
    );
    if (choisie != null) {
      setState(() => _date = choisie);
      state.didChange(choisie);
    }
  }

  Future<void> _choisirHeure() async {
    final choisie = await showTimePicker(
      context: context,
      initialTime: _heure ?? TimeOfDay.now(),
    );
    if (choisie != null) {
      setState(() => _heure = choisie);
    }
  }

  String _formaterHeure(TimeOfDay t) =>
      '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

  Future<void> _soumettre() async {
    // Déclenche tous les validators (titre, date, type, secrétaire)
    if (!_formKey.currentState!.validate()) return;

    setState(() => _enEnvoi = true);

    try {
      final reunion = <String, Object?>{
        'titre': _titreCtrl.text.trim(),
        'date_reunion': DateFormat('yyyy-MM-dd').format(_date!),
        'heure_debut': _heure != null ? _formaterHeure(_heure!) : null,
        'lieu': _lieuCtrl.text.trim().isEmpty ? null : _lieuCtrl.text.trim(),
        'type_reunion': _type,
        'ordre_du_jour': _ordreDuJourCtrl.text.trim().isEmpty
            ? null
            : _ordreDuJourCtrl.text.trim(),
        'president':
            _presidentCtrl.text.trim().isEmpty ? null : _presidentCtrl.text.trim(),
        'secretaire': _secretaireCtrl.text.trim(),
        // pas besoin de "statut" -> la table met "en_cours" par défaut
      };

      final id = await DbHelper().ajouterReunion(reunion);

      // On retient ce secrétaire pour pré-remplir la prochaine création.
      await PrefService.setSecretaireDefaut(_secretaireCtrl.text.trim());

      if (!mounted) return;

      // pushReplacementNamed : pas de retour possible vers ce formulaire vide.
      Navigator.pushReplacementNamed(context, '/seance', arguments: id);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Erreur lors de la création : $e')),
      );
      setState(() => _enEnvoi = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Nouvelle réunion')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextFormField(
              controller: _titreCtrl,
              decoration: const InputDecoration(
                labelText: 'Titre / objet de la réunion *',
                border: OutlineInputBorder(),
              ),
              textCapitalization: TextCapitalization.sentences,
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? 'Le titre est obligatoire' : null,
            ),
            const SizedBox(height: 16),

            // ── Date (obligatoire) ──
            FormField<DateTime>(
              initialValue: _date,
              validator: (_) => _date == null ? 'La date est obligatoire' : null,
              builder: (state) {
                return InkWell(
                  onTap: () => _choisirDate(state),
                  child: InputDecorator(
                    decoration: InputDecoration(
                      labelText: 'Date de la réunion *',
                      border: const OutlineInputBorder(),
                      suffixIcon: const Icon(Icons.calendar_today),
                      errorText: state.errorText,
                    ),
                    child: Text(
                      _date == null
                          ? 'Sélectionner une date'
                          : DateFormat('dd/MM/yyyy').format(_date!),
                    ),
                  ),
                );
              },
            ),
            const SizedBox(height: 16),

            // ── Heure (optionnelle) ──
            InkWell(
              onTap: _choisirHeure,
              child: InputDecorator(
                decoration: const InputDecoration(
                  labelText: 'Heure de début (optionnel)',
                  border: OutlineInputBorder(),
                  suffixIcon: Icon(Icons.access_time),
                ),
                child: Text(_heure == null ? 'Non précisée' : _formaterHeure(_heure!)),
              ),
            ),
            const SizedBox(height: 16),

            TextFormField(
              controller: _lieuCtrl,
              decoration: const InputDecoration(
                labelText: 'Lieu (optionnel)',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),

            // ── Type (obligatoire) ──
            DropdownButtonFormField<String>(
              initialValue: _type,
              decoration: const InputDecoration(
                labelText: 'Type de réunion *',
                border: OutlineInputBorder(),
              ),
              items: const [
                DropdownMenuItem(value: 'Ordinaire', child: Text('Ordinaire')),
                DropdownMenuItem(value: 'Extraordinaire', child: Text('Extraordinaire')),
              ],
              onChanged: (v) => setState(() => _type = v ?? 'Ordinaire'),
              validator: (v) => (v == null || v.isEmpty) ? 'Choisissez un type' : null,
            ),
            const SizedBox(height: 16),

            TextFormField(
              controller: _ordreDuJourCtrl,
              maxLines: 5,
              decoration: const InputDecoration(
                labelText: 'Ordre du jour (optionnel)',
                hintText: '1. Bilan financier\n2. Élections\n3. Divers',
                border: OutlineInputBorder(),
                alignLabelWithHint: true,
              ),
            ),
            const SizedBox(height: 16),

            TextFormField(
              controller: _presidentCtrl,
              decoration: const InputDecoration(
                labelText: 'Président de séance (optionnel)',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),

            TextFormField(
              controller: _secretaireCtrl,
              decoration: const InputDecoration(
                labelText: 'Nom du secrétaire *',
                border: OutlineInputBorder(),
              ),
              validator: (v) => (v == null || v.trim().isEmpty)
                  ? 'Le nom du secrétaire est obligatoire'
                  : null,
            ),
            const SizedBox(height: 24),

            ElevatedButton.icon(
              onPressed: _enEnvoi ? null : _soumettre,
              icon: _enEnvoi
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.check),
              label: Text(_enEnvoi ? 'Création...' : 'Créer la réunion'),
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
            ),
          ],
        ),
      ),
    );
  }
}