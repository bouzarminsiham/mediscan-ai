# MediScan AI : application mobile

Application Flutter de pré-diagnostic médical assisté par IA (projet ENSA Marrakech, module Développement Mobile).

> **Avertissement** : l'application ne fournit pas de diagnostic médical. Les résultats sont des pistes indicatives et ne remplacent pas l'avis d'un professionnel de santé.

## Prérequis

- Flutter SDK (version : `À COMPLÉTER`, voir `flutter --version`)
- Google Chrome (le plus simple pour tester) ou un émulateur Android
- Le backend lancé en local (voir `backend/README.md`)

Vérifier l'installation : `flutter doctor`

## Lancer l'application

```bash
cd mobile
flutter pub get
flutter run -d chrome
```

Pendant l'exécution : `r` recharge le code, `R` redémarre l'app, `q` quitte.

### Adresse du backend

L'URL est définie dans `lib/core/config.dart` (par défaut `http://localhost:8000`). Pour la changer sans modifier le code :

```bash
# Émulateur Android (localhost y désigne l'émulateur lui-même)
flutter run --dart-define=API_URL=http://10.0.2.2:8000

# Serveur déployé
flutter run --dart-define=API_URL=https://adresse-du-serveur
```

Le backend doit autoriser CORS pour que l'app web (Chrome) puisse l'appeler.

## Architecture

```
lib/
├── main.dart                 point d'entrée (ProviderScope + MaterialApp)
├── core/                     éléments communs à toute l'app
│   ├── theme.dart            couleurs et styles de la charte graphique
│   └── config.dart           URL du backend
└── features/                 un dossier par module
    └── <module>/
        ├── data/             modèles et appels au backend (dio)
        ├── application/      état et logique (Riverpod)
        └── presentation/     écrans et widgets
```

Chaque couche ne dépend que de celle du dessous : `presentation` → `application` → `data`. Les écrans ne font jamais d'appel réseau.

### Règles

- Une feature n'importe jamais un fichier d'une autre feature. Ce qui est partagé passe par `core/`.
- Les modifications de `core/` sont à discuter avec le responsable du design system.
- Gestion d'état : Riverpod. Appels HTTP : dio.

### Client HTTP partagé

Le client Dio est fourni par `apiDioProvider` dans `lib/core/api_client.dart`.
M1 l'utilise pour les requêtes d'authentification. Les autres modules, dont M3,
pourront l'injecter dans leur dépôt depuis leur provider Riverpod, par exemple :

```dart
final featureRepositoryProvider = Provider(
  (ref) => FeatureRepository(dio: ref.watch(apiDioProvider)),
);
```

Le dépôt de M3 n'est pas encore raccordé à ce client. Les modules qui l'adoptent
ne doivent pas créer leur propre instance `Dio` et doivent coordonner le
raccordement avec M1/M5.

Au démarrage, M1 vérifie le profil avec le client partagé : un jeton valide
ouvre l'accueil, un jeton expiré est renouvelé par l'intercepteur et une session
irrécupérable revient à l'écran de connexion. Depuis l'accueil, l'icône de
profil ouvre l'écran « Mon profil ».

## Modules et responsables

| Dossier | Contenu | Responsable |
|---|---|---|
| `core/` | thème, navigation, composants communs | M5 |
| `features/auth` | authentification | M1 |
| `features/diagnosis_image` | analyse de photo (écrans 5 et 7) | M2 |
| `features/diagnosis_text` | accueil et saisie des symptômes (écrans 4 et 6) | M3 |
| `features/history` | historique et stockage | M4 |
| `features/notifications` | notifications | M6 |
| `features/privacy` | RGPD et confidentialité | M7 |

## Module diagnosis_text (M3)

- `home_screen.dart` : écran 4, accueil.
- `symptom_input_screen.dart` : écran 6, saisie du texte puis appel `POST /api/v1/diagnoses/text`.
- `diagnosis_result_view.dart` : affichage selon le statut renvoyé par le backend : `emergency`, `too_short`, `inconclusive`, `conclusive`.

Le nombre de mots minimum (`kMinWords` dans `symptom_input_screen.dart`) doit rester égal à `MIN_WORDS` du backend (`backend/app/modules/diagnoses/text_rules.py`).

### Points provisoires

- La navigation entre écrans utilise `Navigator.push` en attendant `go_router` (M5).
- « Derniers résultats » de l'accueil utilise de fausses données, à remplacer par l'historique (M4).
- L'écran de résultat sera à fusionner avec celui de M2 (écran de résultat unique).
- Seuil de confiance et nombre de mots minimum : à valider avec l'encadrant.

## Qualité

```bash
flutter analyze    # analyse statique
flutter test       # tests (À COMPLÉTER : aucun test pour l'instant)
```

## Contribuer

- Branches : `feature/<sujet>`, Pull Request vers `develop`, relecture obligatoire.
- Commits au format Conventional Commits : `feat(diagnosis-text): ...`, `fix(...)`, `chore(...)`.
- Avant chaque PR : `flutter analyze` doit passer sans erreur.

## Notes

- `package:flutter/material.dart` est déprécié dans les versions récentes de Flutter au profit de `material_ui`. La migration (`dart fix --apply --code=migrate_design_widgets`) doit se faire en même temps pour toute l'équipe.