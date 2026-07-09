import 'package:flutter/material.dart';
import 'package:speech_to_text/speech_to_text.dart';
import 'package:permission_handler/permission_handler.dart';

/// Widget réutilisable de capture vocale.
/// Remplit le TextEditingController qu'on lui passe.
///
/// Utilisation :
/// ```
/// WidgetAudio(controller: _contenuCtrl)
/// ```
class WidgetAudio extends StatefulWidget {
  /// Le contrôleur qui sera rempli par la transcription
  final TextEditingController controller;

  /// Optionnel : appelé à chaque mot reconnu (pour scroll auto, etc.)
  final void Function(String texte)? onTexteChange;

  const WidgetAudio({
    super.key,
    required this.controller,
    this.onTexteChange,
  });

  @override
  State<WidgetAudio> createState() => _WidgetAudioState();
}

class _WidgetAudioState extends State<WidgetAudio> {
  final SpeechToText _speech = SpeechToText();
  bool _initialise = false;
  bool _enregistrement = false;
  String _statut = "Appuyez sur le micro pour démarrer";

  // Texte déjà confirmé (les phrases terminées)
  String _texteFinal = "";

  @override
  void initState() {
    super.initState();
    _initialiser();
  }

  /// Demande la permission micro et initialise le moteur
  Future<void> _initialiser() async {
    // 1) Demander la permission micro à l'utilisateur
    final permission = await Permission.microphone.request();
    if (permission != PermissionStatus.granted) {
      setState(() => _statut = "❌ Permission micro refusée");
      return;
    }

    // 2) Initialiser le service de reconnaissance vocale
    _initialise = await _speech.initialize(
      onError: (err) {
        setState(() => _statut = "Erreur : ${err.errorMsg}");
      },
      onStatus: (s) {
        // Quand le service revient en "notListening", on s'assure que l'UI suit
        if (s == "notListening" && _enregistrement) {
          setState(() => _enregistrement = false);
        }
      },
    );

    if (!_initialise) {
      setState(() => _statut = "❌ Reconnaissance vocale indisponible");
    } else {
      setState(() => _statut = "Prêt — appuyez sur le micro");
    }
  }

  /// Démarre l'écoute
  Future<void> _demarrer() async {
    if (!_initialise) return;

    // On garde le texte déjà présent dans le textarea
    _texteFinal = widget.controller.text.isNotEmpty
        ? "${widget.controller.text} "
        : "";

    setState(() {
      _enregistrement = true;
      _statut = "🎤 Enregistrement... parlez";
    });

    await _speech.listen(
      localeId: "fr_FR",                       // langue : français
      listenFor: const Duration(minutes: 5),   // durée max d'une session
      pauseFor: const Duration(seconds: 5),    // s'arrête après 5s de silence
      listenOptions: SpeechListenOptions(
        partialResults: true,                  // résultats au fur et à mesure
        cancelOnError: true,
      ),
      onResult: (result) {
        final reconnu = result.recognizedWords;
        // Met à jour le contrôleur avec : texte précédent + texte reconnu
        widget.controller.text = _texteFinal + reconnu;
        // Place le curseur à la fin
        widget.controller.selection = TextSelection.fromPosition(
          TextPosition(offset: widget.controller.text.length),
        );
        widget.onTexteChange?.call(widget.controller.text);

        // Si c'est un résultat final, on le confirme dans _texteFinal
        if (result.finalResult) {
          _texteFinal = "${widget.controller.text} ";
        }
      },
    );
  }

  /// Arrête l'écoute
  Future<void> _arreter() async {
    await _speech.stop();
    setState(() {
      _enregistrement = false;
      _statut = "✓ Terminé — vous pouvez corriger le texte";
    });
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.grey.shade100,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade300),
      ),
      child: Column(
        children: [
          Row(
            children: [
              // Bouton micro principal
              ElevatedButton.icon(
                onPressed: _initialise && !_enregistrement ? _demarrer : null,
                icon: const Icon(Icons.mic),
                label: const Text("Démarrer"),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.red,
                  foregroundColor: Colors.white,
                ),
              ),
              const SizedBox(width: 12),

              // Bouton stop
              ElevatedButton.icon(
                onPressed: _enregistrement ? _arreter : null,
                icon: const Icon(Icons.stop),
                label: const Text("Arrêter"),
              ),
              const SizedBox(width: 12),

              // Indicateur visuel pendant l'enregistrement
              if (_enregistrement)
                const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.red,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            _statut,
            style: TextStyle(
              fontSize: 12,
              color: Colors.grey.shade700,
              fontStyle: FontStyle.italic,
            ),
          ),
        ],
      ),
    );
  }
}