# Authentification et profil

Cette page décrit les routes M1, la configuration requise et les limites
actuelles de l’authentification MediScan AI. Le contrat complet, en anglais,
est dans [openapi.yaml](api/openapi.yaml).

## Préparer le backend

Installez les dépendances depuis `backend`, puis générez une clé Fernet une
seule fois :

```powershell
Set-Location backend
python -m pip install -e ".[dev]"
python -c "from cryptography.fernet import Fernet; print(Fernet.generate_key().decode())"
```

Placez la clé générée dans `backend/.env` pour un lancement direct, ou dans
`infra/.env` pour Docker Compose :

```dotenv
PROFILE_ENCRYPTION_KEY=<clé-fernet-générée>
```

Ne versionnez pas cette clé et conservez-la dans un emplacement protégé. Ne la
générez pas à chaque démarrage : les noms enregistrés ne pourraient plus être
déchiffrés avec une nouvelle clé. Une clé absente ou mal formée bloque
explicitement le chiffrement et le déchiffrement. Une clé bien formée mais
différente de celle qui a servi à chiffrer les noms ne permet pas de lire les
anciennes valeurs; ne la remplacez pas sans organiser une rotation de clé.

Appliquez les migrations avant de lancer l’API :

```powershell
python -m alembic upgrade head
python -m uvicorn app.main:app --reload
```

Alembic crée les tables nécessaires sur une base vide et ajoute la colonne du
profil à la table `users` déjà présente. L’application ne crée pas son schéma
au démarrage. Les migrations sont à exécuter en ligne, contre la base ciblée.

## Routes d’authentification

Toutes les routes ci-dessous sont préfixées par `/api/v1`.

| Route | Fonction | Réponses principales |
|---|---|---|
| `POST /auth/register` | Créer un compte (`email`, mot de passe d’au moins 8 caractères avec au moins une lettre et un chiffre) | `201`, `409` si l’adresse existe, `422` si les données sont invalides, `429` si la limite est atteinte |
| `POST /auth/login` | Vérifier les identifiants et recevoir les tokens | `200`, `401` si les identifiants sont invalides, `429` si la limite est atteinte |
| `POST /auth/refresh` | Échanger un refresh token actif contre un nouvel access token | `200`, `401` si le token est invalide, expiré, révoqué ou non enregistré |
| `POST /auth/logout` | Révoquer le refresh token fourni | `204` sans corps, `401` si le token est invalide ou expiré |

Les access tokens expirent après 15 minutes et les refresh tokens après 7 jours
par défaut. Ces durées sont configurables avec `JWT_ACCESS_MINUTES` et
`JWT_REFRESH_DAYS`.

À la connexion, le backend conserve l’empreinte SHA-256 du refresh token, jamais
sa valeur brute. Le renouvellement vérifie que le token est signé, non expiré,
enregistré et non révoqué. Répéter le logout d’un refresh token signé et non
expiré est sans effet supplémentaire.

Le logout invalide le refresh token, mais pas un access token déjà émis : les
routes qui l’acceptent peuvent encore l’accepter jusqu’à son expiration. Le
client mobile supprime ses tokens locaux même si la requête de logout échoue;
dans ce cas, la révocation côté serveur n’est pas confirmée.

Le client Dio partagé ajoute l’access token aux requêtes protégées. Après un
`401`, il tente une seule fois de renouveler l’access token et de rejouer la
requête. Si le renouvellement échoue, il efface la session locale et renvoie
l’utilisateur à l’écran de connexion.

## Profil

`GET /users/me` lit le profil authentifié. `PUT /users/me` remplace le champ
`full_name`, facultatif et limité à 120 caractères. Une valeur omise, `null` ou
vide après suppression des espaces efface le nom.

Le nom est chiffré avec Fernet avant d’être écrit dans
`users.full_name_encrypted`. Le chiffrement authentifié permet aussi de
détecter une valeur altérée. Si la clé de chiffrement n’est pas disponible,
l’API répond `503`; si un nom stocké ne peut pas être déchiffré, sa lecture
répond `500`. La clé doit être conservée et sauvegardée de manière sécurisée.
Toute rotation doit préserver l’accès aux valeurs déjà chiffrées.

## Limitation des tentatives

Les limites actuelles sont appliquées par adresse IP et par processus :

- connexion : 10 tentatives par fenêtre glissante de 60 secondes;
- inscription : 5 tentatives par fenêtre glissante d’une heure.

Une tentative au-delà de la limite reçoit `429 Too Many Requests` et
`Retry-After`, exprimé en secondes avant la prochaine tentative autorisée.

Le compteur est en mémoire, borné à 10 000 entrées, réinitialisé au
redémarrage et non partagé entre plusieurs processus ou instances. Il utilise
l’adresse du client telle qu’elle est fournie par ASGI; il ne lit pas
`X-Forwarded-For`. En conséquence, derrière un proxy, la limite peut utiliser
l’adresse du proxy plutôt que celle de l’utilisateur. Un déploiement
multi-instance ou derrière un proxy devra configurer une stratégie de proxy de
confiance et un limiteur partagé avant de compter sur ces limites comme
protection distribuée.
