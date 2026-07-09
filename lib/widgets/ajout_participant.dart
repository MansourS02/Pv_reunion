import 'package:flutter/material.dart';

/// Mini-formulaire d'ajout d'un présent : 3 champs + bouton "+".
/// Ne connaît rien de SQLite — il délègue l'ajout via [onAjouter] et se
/// vide automatiquement une fois l'ajout terminé avec succès.
class AjoutParticipant extends StatefulWidget {
  /// Appelé avec (nom, prenom, fonction). `fonction` peut être null.
  /// Doit faire l'insertion en base (await DbHelper().ajouterParticipant(...))
  /// puis recharger la liste côté parent.
  final Future<void> Function(String nom, String prenom, String? fonction) onAjouter;

  const AjoutParticipant({super.key, required this.onAjouter});

  @override
  State<AjoutParticipant> createState() => _AjoutParticipantState();
}

class _AjoutParticipantState extends State<AjoutParticipant> {
  final _nomCtrl = TextEditingController();
  final _prenomCtrl = TextEditingController();
  final _fonctionCtrl = TextEditingController();
  bool _enEnvoi = false;

  @override
  void dispose() {
    _nomCtrl.dispose();
    _prenomCtrl.dispose();
    _fonctionCtrl.dispose();
    super.dispose();
  }

  Future<void> _ajouter() async {
    final nom = _nomCtrl.text.trim();
    final prenom = _prenomCtrl.text.trim();
    final fonction = _fonctionCtrl.text.trim();

    if (nom.isEmpty || prenom.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Le nom et le prénom sont obligatoires')),
      );
      return;
    }

    setState(() => _enEnvoi = true);
    try {
      await widget.onAjouter(nom, prenom, fonction.isEmpty ? null : fonction);
      // On vide les champs seulement si l'ajout a réussi.
      _nomCtrl.clear();
      _prenomCtrl.clear();
      _fonctionCtrl.clear();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Erreur lors de l'ajout : $e")),
        );
      }
    } finally {
      if (mounted) setState(() => _enEnvoi = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: TextField(
            controller: _nomCtrl,
            decoration: const InputDecoration(labelText: 'Nom', isDense: true),
            textCapitalization: TextCapitalization.words,
            onSubmitted: (_) => _ajouter(),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: TextField(
            controller: _prenomCtrl,
            decoration: const InputDecoration(labelText: 'Prénom', isDense: true),
            textCapitalization: TextCapitalization.words,
            onSubmitted: (_) => _ajouter(),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: TextField(
            controller: _fonctionCtrl,
            decoration: const InputDecoration(labelText: 'Fonction', isDense: true),
            textCapitalization: TextCapitalization.words,
            onSubmitted: (_) => _ajouter(),
          ),
        ),
        const SizedBox(width: 6),
        _enEnvoi
            ? const Padding(
                padding: EdgeInsets.all(8.0),
                child: SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              )
            : IconButton(
                onPressed: _ajouter,
                icon: const Icon(Icons.add_circle, color: Colors.teal),
                tooltip: 'Ajouter ce présent',
              ),
      ],
    );
  }
}