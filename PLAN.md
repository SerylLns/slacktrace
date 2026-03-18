## Plan complet — Slack Support Tracker (Stealth Mode)

---

### Structure du projet

```
slack-support-bot/
│
├── .env                    # Tokens (xoxc + xoxd) — jamais commité
├── .env.example            # Template vide pour l'équipe
├── .gitignore
│
├── config.py               # Chargement config + validation tokens
├── slack_client.py         # Wrapper API Slack (stealth)
├── db.py                   # Toute la logique SQLite
├── bot.py                  # Boucle principale + orchestration
├── digest.py               # Résumé quotidien dans Slack
├── token_check.py          # Détection expiration + alerte
│
├── tickets.db              # Généré automatiquement
└── logs/
    └── bot.log
```

---

### Les modules un par un

**`config.py`** — Source unique de vérité
```
- Lit le .env
- Valide que xoxc + xoxd sont présents
- Expose CHANNEL_ID, DIGEST_HOUR, EMOJI_MAP
- Fonction reload_config() → relire le .env sans redémarrer le bot
```

**`slack_client.py`** — Wrapper stealth
```
- Headers xoxc/xoxd injectés sur chaque requête
- Méthodes : get_messages(), get_reactions(), add_reaction(), post_message()
- Détecte les erreurs d'auth (token expired → déclenche alerte)
- Retry automatique x3 sur erreur réseau
```

**`db.py`** — SQLite
```sql
tickets:
  ts          TEXT PK   -- timestamp Slack = ID unique du message
  channel     TEXT
  user_id     TEXT
  user_name   TEXT
  text        TEXT
  status      TEXT      -- open / in_progress / resolved
  assigned_to TEXT
  created_at  DATETIME
  updated_at  DATETIME
```

**`bot.py`** — Boucle principale
```
Toutes les 60s :
  1. Fetch messages #support des dernières 24h
  2. Pour chaque message → INSERT if not exists
  3. Fetch reactions de chaque ticket ouvert
  4. UPDATE statut selon les emojis détectés :
       👀  →  in_progress  + assigned_to = qui a réagi
       ✅  →  resolved
       🔁  →  open         (reouverture)
```

**`digest.py`** — Résumé quotidien
```
Chaque jour à heure fixe (ex: 9h00) :
  - Requête SQLite → tickets open + in_progress
  - Post dans #support :
      "📋 3 tickets ouverts · 1 en cours · 12 résolus cette semaine"
  - Liste les tickets open avec lien vers le message original
```

**`token_check.py`** — Gestion expiration
```
Toutes les heures :
  - Appel ping léger à l'API Slack (auth.test)
  - Si 401/invalid_auth :
      → Log l'erreur
      → Post message dans #support ou DM à toi :
        "⚠️ Token expiré — mets à jour le .env puis fais `touch .env`"
  - Le bot surveille le fichier .env avec watchdog
  - Dès que .env est modifié → reload_config() automatique → repart sans redémarrage
```

---

### Flow de refresh token (le point clé)

```
Token expire
    │
    ▼
Bot envoie alerte Slack "⚠️ Token expiré"
    │
    ▼
Tu vas sur slack.com → F12 → DevTools
Copie nouveaux xoxc + xoxd
    │
    ▼
Tu colles dans .env  (30 secondes)
    │
    ▼
watchdog détecte le changement de .env
    │
    ▼
Bot reload config automatiquement ✅
Aucun redémarrage manuel
```

---

### Dépendances Python

```bash
pip install requests python-dotenv apscheduler watchdog
```

| Lib | Rôle |
|---|---|
| `requests` | Appels API Slack |
| `python-dotenv` | Lecture `.env` |
| `apscheduler` | Digest quotidien planifié |
| `watchdog` | Surveillance fichier `.env` |

Pas de framework lourd, que du standard.

---

### Les emojis de statut

| Emoji | Statut | Signification |
|---|---|---|
| 👀 | `in_progress` | Quelqu'un s'en occupe |
| ✅ | `resolved` | Réglé |
| 🔁 | `open` | Réouverture |
| 🚫 | ignoré | Pas un vrai support |

Configurables dans `.env` → tu changes l'emoji sans toucher au code.

---

### Ce qu'on ne fait PAS (volontairement)

- Pas d'interface web → tout reste dans Slack
- Pas de base distante → SQLite local suffit
- Pas de Docker → tu lances `python bot.py` et c'est tout

---

