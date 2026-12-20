# MediTrack

Application mobile Flutter d'aide à l'observance pour les patients atteints de maladies chroniques et les personnes âgées : rappels de médicaments, alarme sonore à l'heure de prise, alerte SMS d'un proche (tuteur) en cas d'oubli et rapport PDF pour le médecin.

> Projet étudiant. Application testée sur Android (Samsung Galaxy A04, Android 14).

## Fonctionnalités

- **Gestion des médicaments et des traitements** : nom, dosage, forme, stock, seuil d'alerte, fréquence, horaires, dates de début et de fin.
- **Rappels** : notification 10 minutes avant la prise, puis alarme sonore à l'heure exacte (flux « alarme » d'Android, environ 2 minutes) avec un écran d'alarme proposant « J'ai pris » et « Je ne prends pas ».
- **Suivi des prises** : « J'ai pris » décrémente le stock et enregistre la prise ; « Je ne prends pas » enregistre la dose comme manquée ; sans réponse, la dose est notée manquée après 30 minutes.
- **Alerte du tuteur par SMS** en cas de dose manquée (30 minutes après l'heure prévue), dans la langue de l'application.
- **Scan de la boîte du médicament** avec la caméra : le nom et le dosage sont reconnus par OCR (Google ML Kit) et pré-remplissent le formulaire.
- **Historique et statistiques** : taux d'observance sur 7 jours, 30 jours et 3 mois.
- **Rapport PDF** pour le médecin, généré dans la langue de l'application.
- **Multilingue** : français, anglais, arabe (avec affichage de droite à gauche).
- **Mode senior** : textes et boutons agrandis.
- **Lecture vocale** (synthèse vocale) des rappels.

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
| Base de données locale | `sqflite` |
| Notifications et alarmes | `flutter_local_notifications`, `android_alarm_manager_plus`, `timezone`, `flutter_timezone` |
| Son d'alarme | `audioplayers` |
| SMS | `telephony_sms` |
| Caméra et OCR | `camera`, `google_mlkit_text_recognition` |
| PDF | `pdf`, `printing` |
| Langues | `easy_localization` |
| Synthèse vocale | `flutter_tts` |
| Préférences | `shared_preferences` |

## Structure du projet

```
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

Base de données : tables `users`, `medicaments`, `traitements` et `prises_log` (statuts `PRIS`, `RETARD`, `MANQUE`).

## Installation

Prérequis : Flutter (version stable récente), Android Studio ou le SDK Android, un téléphone Android ou un émulateur.

```bash
git clone https://github.com/Douae-Ben-07/MediTrack.git
cd MediTrack
flutter pub get
flutter run
```

Pour un téléphone branché en USB : `flutter devices`, puis `flutter run -d <identifiant>`.

### Autorisations demandées sur Android

Notifications, alarmes et rappels (alarmes exactes), notifications en plein écran, caméra, envoi de SMS. Pour que l'alarme sonne de façon fiable, désactivez l'optimisation de batterie pour MediTrack (sur Samsung : « Non restreinte » et « Mise en veille des applis inutilisées » désactivée).

## Limites connues

- L'OCR lit le texte **imprimé** (boîtes de médicaments) ; il ne lit pas l'écriture manuscrite des ordonnances.
- L'envoi automatique de SMS ne fonctionne que sur Android.
- La base de données est locale : pas de synchronisation entre appareils.

## Équipe

| Membre | Responsabilités | Dossiers |
|---|---|---|
| **Houda MERZOUKI** | Services (backend) : notifications, alarme sonore et écran d'alarme, suivi des doses manquées et SMS au tuteur, OCR (scan de la boîte), rapport PDF, synthèse vocale | `lib/services/` |
| **Aya SGHIOUER** | Interface de l'application (frontend) : écrans, widgets, navigation, modèles du domaine et éléments communs | `lib/presentation/`, `lib/domain/`, `lib/core/` |
| **Douae BENYACHOU** | Base de données SQLite (tables, requêtes, accès aux données) et point d'entrée de l'application | `lib/data/`, `lib/main.dart` |
