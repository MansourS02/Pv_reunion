import 'package:flutter/material.dart';
import '../data/prefs_service.dart';

class ParametresScreen extends StatefulWidget {
  const ParametresScreen({super.key});

  @override
  State<ParametresScreen> createState() => _ParametresScreenState();
}

class _ParametresScreenState extends State<ParametresScreen> {
  final _formKey = GlobalKey<FormState>();

  final TextEditingController _secretaireCtrl = TextEditingController();
  final TextEditingController _associationCtrl = TextEditingController();
  String _typeDefaut = 'Ordinaire';
  bool _themeSombre = false;
  bool _chargement = true;

  @override
  void initState() {
    super.initState();
    _chargerPreferences();
  }

  @override
  void dispose() {
    _secretaireCtrl.dispose();
    _associationCtrl.dispose();
    super.dispose();
  }

  Future<void> _chargerPreferences() async {
    final secretaire = await PrefService.getSecretaireDefaut();
    final association = await PrefService.getAssociationNom();
    final themeSombre = await PrefService.getThemeSombre();
    final typeDefaut = await PrefService.getTypeDefaut();

    if (!mounted) return;
    setState(() {
      _secretaireCtrl.text = secretaire ?? '';
      _associationCtrl.text = association ?? '';
      _themeSombre = themeSombre;
      _typeDefaut = typeDefaut;
      _chargement = false;
    });
  }

  Future<void> _enregistrer() async {
    if (!_formKey.currentState!.validate()) return;

    await PrefService.setSecretaireDefaut(_secretaireCtrl.text.trim());
    await PrefService.setAssociationNom(_associationCtrl.text.trim());
    await PrefService.setThemeSombre(_themeSombre);
    await PrefService.setTypeDefaut(_typeDefaut);

    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Paramètres enregistrés.')));
  }

  Future<void> _reinitialiser() async {
    final confirmer = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Réinitialiser les paramètres'),
        content: const Text(
          'Voulez-vous vraiment remettre tous les paramètres par défaut ?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Annuler'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Oui'),
          ),
        ],
      ),
    );

    if (confirmer != true) return;

    await PrefService.clearAll();
    if (!mounted) return;
    setState(() {
      _secretaireCtrl.text = '';
      _associationCtrl.text = '';
      _typeDefaut = 'Ordinaire';
      _themeSombre = false;
    });
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Paramètres réinitialisés.')));
  }

  @override
  Widget build(BuildContext context) {
    if (_chargement) {
      return Scaffold(
        appBar: AppBar(title: const Text('Paramètres')),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Paramètres')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Préférences de l’application',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _secretaireCtrl,
                decoration: const InputDecoration(
                  labelText: 'Secrétaire par défaut',
                  border: OutlineInputBorder(),
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Veuillez saisir un secrétaire.';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _associationCtrl,
                decoration: const InputDecoration(
                  labelText: 'Nom de l’association',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                value: _typeDefaut,
                decoration: const InputDecoration(
                  labelText: 'Type de réunion par défaut',
                  border: OutlineInputBorder(),
                ),
                items: const [
                  DropdownMenuItem(
                    value: 'Ordinaire',
                    child: Text('Ordinaire'),
                  ),
                  DropdownMenuItem(
                    value: 'Extraordinaire',
                    child: Text('Extraordinaire'),
                  ),
                ],
                onChanged: (value) {
                  if (value != null) {
                    setState(() => _typeDefaut = value);
                  }
                },
              ),
              const SizedBox(height: 12),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Mode sombre'),
                value: _themeSombre,
                onChanged: (value) => setState(() => _themeSombre = value),
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: _enregistrer,
                  icon: const Icon(Icons.save),
                  label: const Text('Enregistrer'),
                ),
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: _reinitialiser,
                  icon: const Icon(Icons.restore),
                  label: const Text('Réinitialiser'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
