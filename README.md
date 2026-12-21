# PULPY AQ — app Android / iOS pour les pucks Renesas EU045

Application compagnon du firmware Arduino **PULPY_GEMINI_ELRS** pour les pucks qualité d'air Renesas EU045
(bleu = intérieur ZMOD4410, vert = extérieur ZMOD4510). Un seul code Flutter pour Android et iPhone.

## Fonctions

- **Plusieurs pucks en même temps** : toutes les pucks à portée apparaissent sans connexion (les mesures sont dans
  leurs paquets d'advertising), et on peut en connecter plusieurs à la fois pour les notifications et les réglages.
  Étoile = connexion automatique dès que la puck est à portée.
- **Tableau de bord** : valeurs colorées par niveau (bon → très mauvais), comparaison intérieur / extérieur,
  batterie, état de la liaison.
- **Fiche capteur** : toutes les grandeurs, historique en graphique (15 min à 7 jours), identifier (clignotement),
  mesurer maintenant, renommer, informations firmware.
- **Changement de l'échantillonnage** : période de mesure de 1 s à 1 h, mode du capteur de gaz standard / ultra basse
  conso, LED, et en avancé intervalle d'advertising, puissance radio, type forcé, délai HS3001.
- **Carte** :
  - *Carte* (OpenStreetMap) ou *Plan* (photo du plan de votre logement) ;
  - **placement des capteurs à la demande** : bouton *Placer* → choix de la puck → toucher la carte, ou « à ma
    position », ou « le puck me suit » (sa position suit le GPS) ;
  - **cartographie** : *Enregistrer* épingle chaque nouvelle mesure à la position de sa puck. En déplaçant une puck de
    pièce en pièce (ou en marchant avec elle), on construit une carte de chaleur interpolée de la grandeur choisie
    (eCO₂, COV, ozone, température, humidité…), avec légende.
- **Conseils** : aérer ou non selon l'eCO₂ intérieur **et** l'indice de l'air extérieur mesuré par la puck verte,
  COV, humidité (moisissures / air sec), température, pics d'ozone, batterie faible, capteur en chauffe.
- **Thème foncé** par défaut (clair / système dans Réglages), export CSV de l'historique.

## Compiler

Prérequis : Flutter (canal stable), Android Studio pour Android, un Mac avec Xcode pour iOS.

```
cd pulpy_aq
flutter create --platforms=android,ios --org fr.pulpygemini --project-name pulpy_aq .
dart run tool/setup_platforms.dart      # permissions Bluetooth / localisation / photos
flutter pub get
flutter test                            # vérifie que l'app et le firmware parlent le même format
flutter run                             # sur un téléphone branché
```

`flutter create .` ne génère que les dossiers `android/` et `ios/` : le code de `lib/` et le `pubspec.yaml` sont
conservés. `tool/setup_platforms.dart` ajoute ensuite les permissions (BLUETOOTH_SCAN / CONNECT, localisation,
Internet pour les fonds de carte ; textes d'usage Bluetooth / localisation / photos sur iOS).

APK de release : `flutter build apk --release`. iPhone : `flutter build ios`, puis signature avec votre compte
Apple dans Xcode (`open ios/Runner.xcworkspace`).

### Sans installer Flutter : GitHub Actions

Le fichier `.github/workflows/build.yml` compile tout seul l'APK Android et une app iOS non signée à chaque push :
mettez le dossier dans un dépôt GitHub, l'APK apparaît dans l'onglet *Actions* (artefact `pulpy_aq-android`).

## Organisation du code

| Fichier | Rôle |
|---|---|
| `lib/ble/protocol.dart` | format des trames, miroir de `eu045_protocol.h` du firmware |
| `lib/ble/puck_manager.dart` | scan continu, connexions multiples, notifications, réglages, historique |
| `lib/map/map_model.dart` | placements, enregistrement des points, interpolation IDW |
| `lib/advice/advisor.dart` | règles des conseils |
| `lib/screens/…` | écrans Capteurs, fiche, réglages de la puck, Carte, Conseils, Réglages |
| `test/protocol_test.dart` | trames de référence produites par les structures C du firmware |

Les données (pucks connues, historique, carte) sont des fichiers JSON dans le dossier documents de l'app.
