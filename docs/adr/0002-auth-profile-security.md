# ADR 0002 — Sécurisation de l’authentification et du profil M1

- **Statut :** Accepté — 29 décembre 2026

## Contexte

Le module M1 fournit l’inscription, la connexion, le renouvellement de session
et la lecture ou la modification du profil. Le nom complet est une donnée
personnelle. Les sessions doivent pouvoir être révoquées, et les routes
d’inscription et de connexion doivent limiter les tentatives répétées.

## Décisions

1. **Profil chiffré :** chiffrer `full_name` avec Fernet avant son stockage dans
   `full_name_encrypted`. La clé `PROFILE_ENCRYPTION_KEY` est fournie par
   l’environnement et conservée hors du dépôt. Le `PUT /users/me` remplace le
   champ : une valeur omise, `null` ou vide efface le nom.
2. **Révocation des sessions :** enregistrer uniquement l’empreinte SHA-256 de
   chaque refresh token dans `refresh_tokens`. Le logout révoque le refresh
   token; le renouvellement refuse les tokens révoqués ou non enregistrés.
3. **Migrations :** créer et faire évoluer le schéma avec Alembic. L’API ne crée
   plus automatiquement les tables au démarrage; les migrations doivent être
   appliquées avant son lancement.
4. **Limitation de débit :** appliquer une fenêtre glissante en mémoire, par IP
   et par processus : 10 tentatives de connexion par minute et 5 inscriptions
   par heure. Une réponse limitée est `429` et porte l’en-tête `Retry-After`.
5. **Client mobile :** utiliser le client Dio partagé de M1 pour ajouter le
   bearer token, tenter un renouvellement après un `401` et mettre fin à la
   session locale si ce renouvellement échoue.

## Conséquences

- La perte de `PROFILE_ENCRYPTION_KEY` rend les noms déjà chiffrés
  indéchiffrables. Une rotation de clé nécessite de déchiffrer puis rechiffrer
  les données avec les deux clés avant de remplacer l’ancienne.
- Les refresh tokens créés avant l’installation de la table de révocation ne
  sont pas enregistrés; les utilisateurs concernés doivent se reconnecter.
- Le logout révoque le refresh token, mais un access token déjà émis reste
  accepté jusqu’à son expiration (15 minutes par défaut).
- L’application efface ses jetons locaux même si le serveur ne peut pas être
  joint. Dans ce cas, elle ne peut pas confirmer la révocation distante.
- Le compteur de débit n’est pas partagé entre processus ou instances et est
  réinitialisé au redémarrage. Un déploiement multi-instance nécessitera un
  stockage partagé ou un limiteur distribué.
- Les tables `users` et `refresh_tokens` et le client Dio partagé sont des
  dépendances intermodules; les changements correspondants doivent être
  coordonnés avec les modules qui les utilisent.
