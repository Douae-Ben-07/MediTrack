# MediTrack

Application mobile Flutter d'aide à l'observance pour les patients atteints de maladies chroniques et les personnes âgées : rappels de médicaments, alarme sonore à l'heure de prise, alerte SMS d'un proche (tuteur) en cas d'oubli et rapport PDF pour le médecin.

> Projet étudiant du module **Développement Mobile** (Pr. Aissa KERKOUR EL MIAD). Application testée sur Android (Samsung Galaxy A04, Android 14).
> Toutes les données présentées sont **fictives**, conformément à la loi 09-08 sur la protection des données personnelles.

## Fonctionnalités

- **Gestion des médicaments et des traitements** : nom, dosage, forme, stock, seuil d'alerte, fréquence, horaires, dates de début et de fin, contact d'urgence et identifiant `nomTraitement`.
- **Rappels** : notification 10 minutes avant la prise, puis alarme sonore à l'heure exacte (flux « alarme » d'Android, environ 2 minutes) avec un écran d'alarme proposant « J'ai pris » et « Je ne prends pas ».
- **Suivi des prises** : « J'ai pris » décrémente le stock et enregistre la prise via `DatabaseHelper` / `PriseRepository` ; « Je ne prends pas » enregistre la dose comme manquée ; sans réponse, la dose est notée manquée après 30 minutes.
- **Alerte du tuteur par SMS** en cas de dose manquée (30 minutes après l'heure prévue), dans la langue de l'application.
- **Scan de la boîte du médicament** avec la caméra : le nom et le dosage sont reconnus par OCR (Google ML Kit) et pré-remplissent le formulaire.
- **Historique et statistiques** : taux d'observance sur 7 jours, 30 jours et 3 mois.
- **Rapport PDF** pour le médecin, généré dans la langue de l'application.
- **Multilingue** : français, anglais, arabe (avec affichage de droite à gauche).
- **Mode senior** : textes et boutons agrandis.
- **Lecture vocale** (synthèse vocale) des rappels via `flutter_tts` (`fr-FR`, `ar-SA`, `en-US`).

## Captures d'écran

### Connexion, compte et accueil

<table><tr><td align="center"><img src="docs/screenshots/00_connexion.jpg" width="200"><br><sub>Connexion</sub></td><td align="center"><img src="docs/screenshots/01_inscription.jpg" width="200"><br><sub>Création de compte</sub></td><td align="center"><img src="docs/screenshots/04_accueil.jpg" width="200"><br><sub>Accueil</sub></td></tr></table>
<table><tr><td align="center"><img src="docs/screenshots/11_accueil_prochaine_prise.jpg" width="200"><br><sub>Prochaine prise</sub></td></tr></table>

### Ajout d'un médicament

<table><tr><td align="center"><img src="docs/screenshots/02_ajout_medicament_vide.jpg" width="200"><br><sub>Formulaire</sub></td><td align="center"><img src="docs/screenshots/03_ajout_medicament_rempli.jpg" width="200"><br><sub>Formulaire rempli</sub></td><td align="center"><img src="docs/screenshots/10_ajout_depuis_scan.jpg" width="200"><br><sub>Pré-rempli par le scan</sub></td></tr></table>

### Scan de la boîte (OCR)

<table><tr><td align="center"><img src="docs/screenshots/09_scanner_ocr.jpg" width="200"><br><sub>Nom et dosage détectés</sub></td></tr></table>

### Traitements et planning

<table><tr><td align="center"><img src="docs/screenshots/06_traitements.jpg" width="200"><br><sub>Traitements</sub></td><td align="center"><img src="docs/screenshots/07_medicaments_du_traitement.jpg" width="200"><br><sub>Médicaments d'un traitement</sub></td><td align="center"><img src="docs/screenshots/08_planning.jpg" width="200"><br><sub>Planning du jour</sub></td></tr></table>

### Notifications

<table><tr><td align="center"><img src="docs/screenshots/05_notifications.jpg" width="200"><br><sub>Boîte de notifications</sub></td></tr></table>

### Alarme à l'heure de prise

<table><tr><td align="center"><img src="docs/screenshots/21_ecran_alarme.jpg" width="200"><br><sub>Écran d'alarme : « J'ai pris » ou « Je ne prends pas »</sub></td></tr></table>

### Alerte SMS du tuteur

<table><tr><td align="center"><img src="docs/screenshots/22_sms_tuteur.jpg" width="360"><br><sub>SMS reçu par le contact d'urgence en cas de dose manquée</sub></td></tr></table>

### Historique des prises

<table><tr><td align="center"><img src="docs/screenshots/12_historique_tout.jpg" width="200"><br><sub>Tout</sub></td><td align="center"><img src="docs/screenshots/13_historique_reussies.jpg" width="200"><br><sub>Réussies</sub></td><td align="center"><img src="docs/screenshots/14_historique_oubliees.jpg" width="200"><br><sub>Oubliées</sub></td></tr></table>
<table><tr><td align="center"><img src="docs/screenshots/15_historique_en_retard.jpg" width="200"><br><sub>En retard</sub></td></tr></table>

### Statistiques et rapport PDF

<table><tr><td align="center"><img src="docs/screenshots/16_statistiques.jpg" width="200"><br><sub>Statistiques</sub></td><td align="center"><img src="docs/screenshots/17_rapport_pdf.jpg" width="200"><br><sub>Rapport pour le médecin</sub></td></tr></table>

### Profil, langue et contact d'urgence

<table><tr><td align="center"><img src="docs/screenshots/18_profil.jpg" width="200"><br><sub>Profil</sub></td><td align="center"><img src="docs/screenshots/19_choix_langue.jpg" width="200"><br><sub>Choix de la langue</sub></td><td align="center"><img src="docs/screenshots/20_contact_urgence.jpg" width="200"><br><sub>Contact d'urgence</sub></td></tr></table>

## Technologies

| Domaine | Paquets |
|---|---|
| Framework | Flutter / Dart |
| Gestion d'état | `provider`, `ChangeNotifier` |
| Base de données locale | `sqflite` |
| Notifications et alarmes | `flutter_local_notifications`, `android_alarm_manager_plus`, `timezone`, `flutter_timezone` |
| Son d'alarme | `audioplayers` |
| SMS | `telephony_sms` |
| Caméra et OCR | `camera`, `google_mlkit_text_recognition` |
| PDF | `pdf`, `printing` |
| Langues | `easy_localization` |
| Synthèse vocale | `flutter_tts` |
| Préférences | `shared_preferences` |

## Architecture

L'application est découpée en quatre couches :

| Couche | Rôle |
|---|---|
| `presentation` | Écrans, widgets, navigation et état de l'interface |
| `domain` | Modèles (médicament, traitement, prise...) |
| `data` | Accès à la base SQLite (`DatabaseHelper`, `PriseRepository`) |
| `services` | Notifications, alarme, SMS, OCR, PDF, synthèse vocale |

```text
lib/
  core/            configuration commune
  data/            DatabaseHelper et dépôts (SQLite)
  domain/          modèles
  presentation/    écrans et widgets
  services/        notifications, alarme, SMS, OCR, PDF, synthèse vocale
assets/
  images/  sounds/  translations/
docs/screenshots/  captures d'écran de ce README
```

### Base de données (SQLite)

| Table | Rôle |
|---|---|
| `users` | Comptes utilisateurs |
| `medicaments` | Médicaments : dosage, forme, stock, seuil, contact d'urgence, dates de début et de fin |
| `traitements` | Traitements de chaque médicament (`nomTraitement`, fréquence, horaires de prise) |
| `prises_log` | Historique de chaque dose, avec son heure prévue |

Points importants :

- Suppression en cascade : supprimer un médicament supprime ses traitements et son historique.
- Un index unique sur `(traitement_id, date_prevue)` empêche d'enregistrer deux fois la même dose.
- La validation d'une prise (statut + stock) se fait dans **une seule transaction** : le stock ne baisse jamais sans que la prise soit enregistrée.
- Les doses oubliées sont rattrapées à l'ouverture de l'historique, même si l'application a été fermée.

### Règles de suivi des doses

| Situation | Statut enregistré |
|---|---|
| « J'ai pris » dans le délai de tolérance après l'heure prévue | `PRIS` |
| « J'ai pris » plus tard | `RETARD` |
| « Je ne prends pas » | `MANQUE` |
| Aucune réponse 30 minutes après l'heure prévue | `MANQUE` + SMS au tuteur |

Le stock diminue uniquement pour `PRIS` et `RETARD`. Si le stock est à zéro, la validation est refusée.

## Installation

Prérequis : Flutter (version stable récente), Android Studio ou le SDK Android, un téléphone Android (7.0 ou plus) ou un émulateur.

    git clone [https://github.com/Douae-Ben-07/MediTrack.git](https://github.com/Douae-Ben-07/MediTrack.git)
    cd MediTrack
    flutter pub get
    flutter run

Pour un téléphone branché en USB : `flutter devices`, puis `flutter run -d <identifiant>`.

### Générer l'APK

    flutter build apk --release

Le fichier est créé dans `build/app/outputs/flutter-apk/app-release.apk`.

### Autorisations demandées sur Android

Notifications, alarmes et rappels (alarmes exactes), notifications en plein écran, caméra, envoi de SMS. Pour que l'alarme sonne de façon fiable, désactivez l'optimisation de batterie pour MediTrack (sur Samsung : « Non restreinte » et « Mise en veille des applis inutilisées » désactivée).

> Les SMS ne partent pas depuis un émulateur : utiliser un téléphone avec une carte SIM.

## Tests

Appareil de test : Samsung Galaxy A04, Android 14.

| Scénario | Résultat attendu | Résultat |
|---|---|---|
| Ajouter un médicament avec 2 prises par jour | 2 rappels programmés | À COMPLÉTER |
| Remplir le formulaire par le scan de la boîte | Nom et dosage pré-remplis | À COMPLÉTER |
| « J'ai pris » à l'heure | Statut Prise, stock −1 | À COMPLÉTER |
| « J'ai pris » après le délai de tolérance | Statut En retard, stock −1 | À COMPLÉTER |
| « Je ne prends pas » | Statut Manquée, stock inchangé | À COMPLÉTER |
| Aucune réponse pendant 30 minutes | Dose manquée + SMS reçu par le tuteur | À COMPLÉTER |
| Stock à zéro | Validation refusée | À COMPLÉTER |
| Changer la langue (FR / EN / AR) | Interface, PDF et SMS traduits | À COMPLÉTER |

Tests automatiques :

    flutter test

## Organisation Git

- Branche principale : `main`.
- Une branche par fonctionnalité (par exemple `feature/database-sqlite`), fusionnée dans `main`.
- L'historique des commits montre la contribution de chaque membre.

## Utilisation d'outils d'IA

Conformément aux règles du module, des outils d'IA (Gemini et Claude) ont été utilisés comme **aide** : explication d'erreurs, correction de bugs, relecture de code et rédaction documentaire. Chaque membre peut expliquer le code dont il est responsable en soutenance.

> À COMPLÉTER : préciser les outils utilisés par chaque membre (la déclaration complète figure aussi dans le rapport).

## Limites connues

- L'OCR lit le texte **imprimé** (boîtes de médicaments) ; il ne lit pas l'écriture manuscrite des ordonnances.
- L'envoi automatique de SMS ne fonctionne que sur Android.
- La base de données est locale : pas de synchronisation entre appareils.
- Les mots de passe sont stockés tels quels dans la base locale (suffisant pour une démonstration, à remplacer par un hachage en production).

## Perspectives

- Synchronisation en ligne et sauvegarde des données.
- Partage du suivi avec le médecin.
- Hachage des mots de passe.
- Version iOS.

## Équipe

| Membre | Rôle et responsabilités | Périmètre |
|---|---|---|
| **Douae BENYACHOU** | Lead / Cheffe de projet — base SQLite (`DatabaseHelper`, dépôts), modèles (`domain/models/`) et providers (`auth_provider`, `medicament_provider`) | `lib/core/`, `lib/data/`, `lib/domain/`, `lib/presentation/providers/`, `lib/main.dart` |
| **Aya SGHIOUER** | Frontend — écrans (`auth`, `home`, `medicaments`, `history`, `senior`), widgets réutilisables et navigation | `lib/presentation/screens/`, `lib/presentation/widgets/` |
| **Houda MERZOUKI** | Services (backend) — notifications, alarme sonore et écran d'alarme, suivi des doses manquées et SMS au tuteur, OCR, rapport PDF | `lib/services/` |