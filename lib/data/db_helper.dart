import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';

/// Singleton pour gérer la base SQLite de l'application PV.
/// Une seule instance dans toute l'application.
class DbHelper {
  // Pattern Singleton
  static final DbHelper _instance = DbHelper._();
  factory DbHelper() => _instance;
  DbHelper._();

  // La base, ouverte une seule fois et réutilisée
  Database? _db;

  /// Getter asynchrone : retourne la base, l'ouvre si nécessaire
  Future<Database> get db async => _db ??= await _ouvrirBase();

  /// Ouvre (et crée si besoin) la base de données
  Future<Database> _ouvrirBase() async {
    final chemin = join(await getDatabasesPath(), "pv_reunion.db");
    return await openDatabase(
      chemin,
      version: 2,
      onConfigure: (db) async {
        // Active les clés étrangères (par défaut désactivées dans SQLite !)
        await db.execute("PRAGMA foreign_keys = ON");
      },
      onCreate: (db, version) async {
        // ──────────────────────────────────────────────────────
        // TABLE 1 : reunions (la table "parent")
        // ──────────────────────────────────────────────────────
        await db.execute('''
          CREATE TABLE reunions (
            id              INTEGER PRIMARY KEY AUTOINCREMENT,
            titre           TEXT NOT NULL,
            date_reunion    TEXT NOT NULL,
            heure_debut     TEXT,
            lieu            TEXT,
            type_reunion    TEXT NOT NULL DEFAULT 'Ordinaire',
            ordre_du_jour   TEXT,
            president       TEXT,
            secretaire      TEXT NOT NULL,
            statut          TEXT NOT NULL DEFAULT 'en_cours',
            date_creation   TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,
            pv_resume       TEXT NOT NULL DEFAULT '',
            pv_contenu      TEXT NOT NULL DEFAULT ''
          )
        ''');

        // ──────────────────────────────────────────────────────
        // TABLE 2 : participants (les présents)
        // ──────────────────────────────────────────────────────
        await db.execute('''
          CREATE TABLE participants (
            id          INTEGER PRIMARY KEY AUTOINCREMENT,
            reunion_id  INTEGER NOT NULL,
            nom         TEXT NOT NULL,
            prenom      TEXT NOT NULL,
            fonction    TEXT,
            FOREIGN KEY (reunion_id) REFERENCES reunions(id)
              ON DELETE CASCADE
          )
        ''');

        // ──────────────────────────────────────────────────────
        // TABLE 3 : interventions (les prises de parole)
        // ──────────────────────────────────────────────────────
        await db.execute('''
          CREATE TABLE interventions (
            id                INTEGER PRIMARY KEY AUTOINCREMENT,
            reunion_id        INTEGER NOT NULL,
            participant_id    INTEGER NOT NULL,
            contenu           TEXT NOT NULL,
            date_intervention TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,
            FOREIGN KEY (reunion_id) REFERENCES reunions(id)
              ON DELETE CASCADE,
            FOREIGN KEY (participant_id) REFERENCES participants(id)
              ON DELETE CASCADE
          )
        ''');

        // ──────────────────────────────────────────────────────
        // DONNÉES DE TEST (pour ne pas démarrer avec une base vide)
        // ──────────────────────────────────────────────────────
        await db.insert("reunions", {
          "titre": "Réunion du bureau — Mai 2026",
          "date_reunion": "2026-05-15",
          "heure_debut": "18:30",
          "lieu": "Maison des associations, Yoff",
          "type_reunion": "Ordinaire",
          "ordre_du_jour":
              "1. Bilan des activités\n2. Préparation de la fête de quartier\n3. Questions diverses",
          "president": "Fatou Diop",
          "secretaire": "Moussa Sow",
          "statut": "en_cours",
        });

        // Participants de la réunion 1
        for (final p in [
          {"nom": "DIOP", "prenom": "Fatou", "fonction": "Présidente"},
          {"nom": "SOW", "prenom": "Moussa", "fonction": "Secrétaire général"},
          {"nom": "BA", "prenom": "Ibrahima", "fonction": "Trésorier"},
          {"nom": "DIALLO", "prenom": "Aminata", "fonction": "Membre"},
        ]) {
          await db.insert("participants", {"reunion_id": 1, ...p});
        }

        // Deux interventions d'exemple
        await db.insert("interventions", {
          "reunion_id": 1,
          "participant_id": 1,
          "contenu":
              "Je déclare la séance ouverte et je vous remercie de votre présence.",
        });
        await db.insert("interventions", {
          "reunion_id": 1,
          "participant_id": 3,
          "contenu":
              "Le solde du compte est positif, nous avons un excédent de 420 000 FCFA ce trimestre.",
        });
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) {
          await db.execute(
            "ALTER TABLE reunions ADD COLUMN pv_resume TEXT NOT NULL DEFAULT ''",
          );
          await db.execute(
            "ALTER TABLE reunions ADD COLUMN pv_contenu TEXT NOT NULL DEFAULT ''",
          );
        }
      },
    );
  }

  // ════════════════════════════════════════════════════════════
  //                    MÉTHODES CRUD
  // ════════════════════════════════════════════════════════════

  // ── RÉUNIONS ──

  /// Insère une nouvelle réunion. Retourne l'id généré (PK auto).
  /// `reunion` doit contenir au minimum : titre, date_reunion,
  /// type_reunion, secretaire. Le statut par défaut est "en_cours"
  /// si non fourni (géré par le DEFAULT de la table).
  Future<int> ajouterReunion(Map<String, Object?> reunion) async {
    final base = await db;
    return await base.insert(
      "reunions",
      reunion,
      conflictAlgorithm: ConflictAlgorithm.abort,
    );
  }

  /// Liste toutes les réunions, triées par date décroissante
  /// (les plus récentes en premier).
  Future<List<Map<String, dynamic>>> listerReunions() async {
    final base = await db;
    return await base.query("reunions", orderBy: "date_reunion DESC, id DESC");
  }

  /// Récupère une réunion par son id. Retourne null si introuvable.
  Future<Map<String, dynamic>?> getReunion(int id) async {
    final base = await db;
    final resultats = await base.query(
      "reunions",
      where: "id = ?",
      whereArgs: [id],
      limit: 1,
    );
    return resultats.isEmpty ? null : resultats.first;
  }

  /// Passe le statut d'une réunion à "terminée" et enregistre le PV généré.
  Future<int> finaliserReunion(
    int id,
    String pvResume,
    String pvContenu,
  ) async {
    final base = await db;
    return await base.update(
      "reunions",
      {"statut": "terminée", "pv_resume": pvResume, "pv_contenu": pvContenu},
      where: "id = ?",
      whereArgs: [id],
    );
  }

  /// Passe le statut d'une réunion à "terminée".
  /// Retourne le nombre de lignes modifiées (0 ou 1).
  Future<int> terminerReunion(int id) async {
    final base = await db;
    return await base.update(
      "reunions",
      {"statut": "terminée"},
      where: "id = ?",
      whereArgs: [id],
    );
  }

  // ── PARTICIPANTS ──

  /// Ajoute un participant (présent) à une réunion.
  /// Retourne l'id généré.
  Future<int> ajouterParticipant(
    int reunionId,
    String nom,
    String prenom,
    String? fonction,
  ) async {
    final base = await db;
    return await base.insert("participants", {
      "reunion_id": reunionId,
      "nom": nom,
      "prenom": prenom,
      "fonction": fonction,
    });
  }

  /// Liste les participants d'une réunion donnée.
  Future<List<Map<String, dynamic>>> listerParticipants(int reunionId) async {
    final base = await db;
    return await base.query(
      "participants",
      where: "reunion_id = ?",
      whereArgs: [reunionId],
      orderBy: "id ASC",
    );
  }

  // ── INTERVENTIONS ──

  /// Enregistre une prise de parole : qui (participantId),
  /// dans quelle réunion (reunionId), et ce qui a été dit (contenu).
  Future<int> ajouterIntervention(
    int reunionId,
    int participantId,
    String contenu,
  ) async {
    final base = await db;
    return await base.insert("interventions", {
      "reunion_id": reunionId,
      "participant_id": participantId,
      "contenu": contenu,
    });
  }

  /// LA REQUÊTE LA PLUS IMPORTANTE — jointure pour le PV.
  /// Renvoie chaque intervention avec le nom/prénom/fonction
  /// du participant qui a parlé, triées chronologiquement.
  Future<List<Map<String, dynamic>>> listerInterventionsAvecParticipant(
    int reunionId,
  ) async {
    final base = await db;
    return await base.rawQuery(
      '''
      SELECT  interventions.id,
              interventions.contenu,
              interventions.date_intervention,
              participants.id          AS participant_id,
              participants.nom,
              participants.prenom,
              participants.fonction
      FROM    interventions
      JOIN    participants ON interventions.participant_id = participants.id
      WHERE   interventions.reunion_id = ?
      ORDER BY interventions.date_intervention ASC
    ''',
      [reunionId],
    );
  }

  // ── BONUS (utiles plus tard, pas obligatoires) ──

  /// Supprime une réunion. Grâce à ON DELETE CASCADE, ses participants
  /// et interventions sont supprimés automatiquement.
  Future<int> supprimerReunion(int id) async {
    final base = await db;
    return await base.delete("reunions", where: "id = ?", whereArgs: [id]);
  }

  /// Modifie le contenu d'une intervention existante (utile si la
  /// transcription doit être corrigée après coup).
  Future<int> modifierIntervention(int id, String nouveauContenu) async {
    final base = await db;
    return await base.update(
      "interventions",
      {"contenu": nouveauContenu},
      where: "id = ?",
      whereArgs: [id],
    );
  }
}
