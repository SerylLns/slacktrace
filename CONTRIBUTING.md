# Contributing to SlackTrace

Merci de l'intérêt pour SlackTrace ! Voici comment contribuer efficacement.

## Setup local

```bash
git clone https://github.com/ton-repo/slacktrace
cd slacktrace
bundle install
cp .env.example .env   # remplir les variables
bin/rails db:create db:migrate
bin/dev
```

## Architecture

```
app/
├── controllers/        # Logique HTTP
├── models/             # ActiveRecord + scopes
├── services/
│   ├── slack/          # Client Slack, poller, reactions, user resolver
│   └── gemini/         # Auto-tagging IA
├── jobs/               # Background jobs (Solid Queue)
├── mailers/            # Emails
└── javascript/
    └── controllers/    # Stimulus controllers
```

**Règles d'architecture :**
- La logique métier va dans `app/services/`, pas dans les controllers ni les models
- Un service = une responsabilité (SRP)
- Les controllers sont fins — ils délèguent aux services

## Lancer les tests

```bash
bin/rails test                        # tous les tests
bin/rails test test/jobs/             # un dossier
bin/rails test test/jobs/slack_event_processor_job_test.rb  # un fichier
```

Les tests utilisent Minitest (natif Rails). Pas de fixtures — les objets sont créés en DB dans chaque test avec teardown.

## Soumettre une PR

1. Fork + branche depuis `main`
2. Un commit par feature logique
3. `bin/rails test` doit passer
4. `bundle exec rubocop` sans erreurs bloquantes
5. PR avec description claire de ce que ça fait et pourquoi

## Variables d'environnement requises

Voir `.env.example`. Pour les tests, les valeurs `xoxb-test` / `test_key` suffisent — les appels Slack/Gemini sont stubbés.

## Ajouter un secret RAILS_MASTER_KEY dans GitHub

Pour que la CI fonctionne :
```
GitHub → Settings → Secrets → Actions → New secret
Name: RAILS_MASTER_KEY
Value: contenu de config/master.key
```

## Ce qu'on cherche

- Bug fixes
- Tests manquants
- Nouvelles intégrations Slack (multi-canal, etc.)
- Améliorations de l'UI

## Ce qu'on ne veut pas

- Dépendances lourdes sans discussion préalable
- Refactors cosmétiques sans valeur fonctionnelle
- Modifications des migrations existantes (créer une nouvelle migration)
