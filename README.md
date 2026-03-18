# SlackTrace

Transforme les messages Slack de tes canaux support en tickets traçables. Assigne, priorise, réponds et résous directement depuis une interface web — tout se synchronise en temps réel sur Slack.

**Stack** : Rails 8.1 · PostgreSQL · Solid Queue · Solid Cache · Solid Cable · Gemini AI

---

## Prérequis

- Ruby 3.4.8
- PostgreSQL 14+
- Un workspace Slack avec droits d'administration

---

## 1. Créer l'application Slack

### 1.1 Créer l'app

1. Va sur [api.slack.com/apps](https://api.slack.com/apps)
2. Clique **Create New App** → **From scratch**
3. Donne un nom (ex: `SlackTrace`) et sélectionne ton workspace
4. Clique **Create App**

### 1.2 Configurer les permissions (OAuth Scopes)

Dans **OAuth & Permissions** → **Bot Token Scopes**, ajoute :

| Scope | Utilité |
|-------|---------|
| `channels:history` | Lire les messages des canaux publics |
| `channels:read` | Lister les canaux |
| `chat:write` | Poster des messages dans les threads |
| `reactions:read` | Lire les réactions emoji |
| `reactions:write` | Ajouter/retirer des réactions |
| `users:read` | Résoudre les noms des utilisateurs |
| `groups:history` | Lire les messages des canaux privés (optionnel) |

### 1.3 Activer les Event Subscriptions

Dans **Event Subscriptions** :

1. Active **Enable Events**
2. **Request URL** : `https://ton-domaine.com/slack/events`
   - Slack va envoyer une requête de vérification — l'app doit être déployée pour valider
3. Dans **Subscribe to bot events**, ajoute :
   - `message.channels`
   - `reaction_added`
   - `reaction_removed`

### 1.4 Installer l'app dans le workspace

1. Va dans **Install App**
2. Clique **Install to Workspace** → Autoriser
3. Copie le **Bot User OAuth Token** (`xoxb-...`) → c'est ton `SLACK_BOT_TOKEN`

### 1.5 Récupérer le Signing Secret

Dans **Basic Information** → **App Credentials** → copie le **Signing Secret** → c'est ton `SLACK_SIGNING_SECRET`

### 1.6 Inviter le bot dans les canaux

Dans chaque canal Slack que tu veux surveiller :

```
/invite @SlackTrace
```

Puis récupère l'ID du canal (clic droit sur le canal → **Copy link** → l'ID est le code en `C...` à la fin) → c'est ton `SLACK_CHANNEL_ID`.

---

## 2. Installation locale

```bash
git clone <repo>
cd slacktrace
cp .env.example .env
```

Remplis `.env` :

```bash
SLACK_BOT_TOKEN=xoxb-...
SLACK_SIGNING_SECRET=...
SLACK_CHANNEL_ID=C...
SLACK_WORKSPACE=monworkspace     # ton sous-domaine slack.com (pour les liens)
GEMINI_API_KEY=...               # api.google.com/gemini
USESEND_API_KEY=...              # usesend.com
APP_HOST=localhost:3000
```

```bash
bundle install
bin/rails db:create db:migrate
bin/rails db:seed                # crée le premier compte admin
bin/dev
```

L'app est disponible sur [http://localhost:3000](http://localhost:3000).

---

## 3. Déploiement avec Dokploy

### 3.1 Variables d'environnement à configurer dans Dokploy

```bash
RAILS_MASTER_KEY=           # contenu de config/master.key
POSTGRES_PASSWORD=          # mot de passe fort pour la DB
RAILS_ENV=production
APP_HOST=ton-domaine.com
SLACK_BOT_TOKEN=xoxb-...
SLACK_SIGNING_SECRET=...
SLACK_CHANNEL_ID=C...
SLACK_WORKSPACE=...
GEMINI_API_KEY=...
USESEND_API_KEY=...
SOLID_QUEUE_IN_PUMA=true
```

### 3.2 Déployer

1. Dans Dokploy → **New Service** → **Application** → connecte le repo Git
2. Type de déploiement : **Docker Compose**
3. Colle les variables d'environnement ci-dessus
4. Clique **Deploy**

Au premier démarrage, PostgreSQL crée automatiquement les 4 bases nécessaires (`slacktrace_production`, `_cache`, `_queue`, `_cable`) via `docker/init-db.sql`.

### 3.3 Après le premier déploiement

Configure l'URL des events Slack avec ton domaine (voir étape 1.3) et valide la vérification Slack.

---

## 4. Chiffrement des settings

Génère les clés de chiffrement pour la table `settings` (tokens stockés en DB) :

```bash
bin/rails db:encryption:init
# → copie l'output dans :
VISUAL="nano" bin/rails credentials:edit
```

Puis migre les données existantes :

```bash
bin/rails db:migrate
```

---

## 5. Créer le premier admin

```bash
bin/rails console
User.create!(name: "Ton Nom", email: "toi@example.com", password: "motdepasse", role: :admin)
```

Ou via le seed si configuré.

---

## Architecture

```
Slack ──webhook──▶ /slack/events ──▶ SlackEventProcessorJob
                                          ├─ nouveau message → Ticket + TagTicketJob (Gemini)
                                          ├─ reply thread   → TicketComment
                                          └─ réaction emoji → changement de statut

Polling (Solid Queue)
  └─ SlackPollJob (toutes les minutes) → sync incrémentale des canaux

Interface web
  ├─ Dashboard  : stats, graphiques, tendances
  ├─ /tickets   : liste filtrée + actions rapides
  └─ /tickets/:id : détail, réponse, historique
```

---

## Variables d'environnement — référence complète

| Variable | Requis | Description |
|----------|--------|-------------|
| `SLACK_BOT_TOKEN` | ✅ | Token bot `xoxb-...` |
| `SLACK_SIGNING_SECRET` | ✅ | Pour vérifier les webhooks |
| `RAILS_MASTER_KEY` | ✅ | Clé de déchiffrement des credentials |
| `POSTGRES_PASSWORD` | ✅ (Docker) | Mot de passe PostgreSQL |
| `APP_HOST` | ✅ | Domaine de l'app (sans `https://`) |
| `SLACK_CHANNEL_ID` | ✅ | Canal(s) à surveiller (`C...`) |
| `SLACK_WORKSPACE` | ✅ | Sous-domaine Slack pour les liens |
| `GEMINI_API_KEY` | ✅ | Auto-tagging des tickets |
| `USESEND_API_KEY` | ✅ | Envoi des emails d'invitation |
| `SOLID_QUEUE_IN_PUMA` | prod | `"true"` pour lancer Solid Queue dans Puma |
