# Backend MediScan AI

## Initialisation locale

Depuis PowerShell, à la racine du dépôt :

```powershell
Set-Location backend
python -m pip install -e ".[dev]"
```

Générez une clé Fernet une seule fois, puis conservez-la dans un fichier local
non versionné ou dans le gestionnaire de secrets de l'environnement :

```powershell
python -c "from cryptography.fernet import Fernet; print(Fernet.generate_key().decode())"
```

Pour une API lancée directement depuis `backend`, copiez cette valeur dans
`backend/.env` sous `PROFILE_ENCRYPTION_KEY` ou définissez-la dans
l'environnement du processus. Avec Docker Compose, utilisez `infra/.env`.
N'inscrivez jamais la clé dans Git et ne la régénérez pas à chaque démarrage :
les noms déjà chiffrés deviennent illisibles sans leur clé d'origine. Une clé
manquante ou invalide bloque explicitement la lecture des noms chiffrés et
l'écriture d'un nom non vide.

## Schéma de la base

Avant le premier démarrage de l'API, appliquez les migrations :

```powershell
python -m alembic upgrade head
python -m uvicorn app.main:app --reload
```

La migration initiale crée la table `users` et la colonne du profil sur une
base vide. Sur la base locale `dev.db` d'avant Alembic, elle conserve les
comptes existants et ajoute seulement `full_name_encrypted`. Le schéma n'est
plus créé automatiquement dans `app/main.py` : `Base.metadata.create_all`
reste utilisé dans les tests isolés, mais le démarrage de l'application exige
maintenant `alembic upgrade head`.

La migration conditionnelle inspecte le schéma existant; utilisez la migration
en ligne (`alembic upgrade head`), pas la génération SQL hors ligne.

Le nom complet est chiffré avec Fernet avant stockage. `PUT /api/v1/users/me`
remplace le profil : un champ `full_name` omis, `null` ou vide efface le nom.

Les connexions enregistrent l'empreinte SHA-256 du refresh token. Après une
migration, les anciens tokens non enregistrés doivent être remplacés en se
reconnectant. `POST /api/v1/auth/logout` marque le token comme révoqué;
`POST /api/v1/auth/refresh` refuse tout token absent, expiré ou révoqué.
