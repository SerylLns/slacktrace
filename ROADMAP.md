# SlackTrace — Roadmap

## ✅ Shipped

- Polling Slack + création automatique de tickets
- Statuts : open / in_progress / pending_info / resolved / ignored
- Priorités auto-détectées + tags Gemini AI
- Actions depuis l'app (assigner, résoudre, répondre, réouvrir)
- Dashboard avec stats, graphiques, tendances
- Filtres : statut, priorité, agent, canal, tag, recherche full-text
- Vue board par agent
- Historique complet des events
- Vrais noms Slack (SlackUser cache)
- Page admin tokens
- Digest quotidien + hebdo
- Token health check
- Invitations utilisateurs (admin, agent, viewer)
- Docker Compose pour Dokploy
- Sécurité : rôles, SSL, CSP, encryption settings

---

## 🚧 En cours — Sprint actuel

### Réponse rapide depuis la liste
Modal inline sur `/tickets` pour répondre sans aller dans le détail.
- [ ] Modal Turbo/Stimulus sur chaque ligne
- [ ] POST vers `tickets#reply` existant
- [ ] Fermeture + feedback sans rechargement

### Filtre "Mes tickets"
Bouton one-click pour voir uniquement les tickets assignés à l'utilisateur connecté.
- [ ] Scope `assigned_to_me` dans `Ticket`
- [ ] Bouton dans les filtres de la liste

### Note interne
Commentaire visible uniquement par les agents, non posté sur Slack.
- [ ] Migration : `internal: boolean` sur `ticket_comments`
- [ ] UI : toggle "Note interne / Réponse Slack" dans le formulaire
- [ ] Badge "🔒 Interne" dans le thread

### Snooze
Reporter un ticket à plus tard avec rappel automatique.
- [ ] Migration : `snoozed_until: datetime` sur `tickets`
- [ ] Statut virtuel `snoozed` (scope, pas enum)
- [ ] UI : bouton "💤 Snooze" + picker (1h, 4h, demain 9h, custom)
- [ ] Job : `SnoozeWakeupJob` — repasse en `open` à l'heure choisie + notif Slack agent

---

## 📋 Backlog validé

### SLA / Alertes dépassement
Badge rouge si ticket High > 4h, Medium > 24h sans résolution.
- Champ `sla_breached_at` ou calcul à la volée
- Section dédiée dans le dashboard

### Bulk actions
Sélectionner N tickets → assigner, résoudre, ignorer en batch.

### Notifications email agents
Email auto quand un ticket est assigné à un agent.

### Heatmap tickets
Quand arrivent les tickets (heure/jour) → calibrer la couverture équipe.

### Fusion de tickets
Merger deux tickets doublons. `merged_into_id` + redirection.

### Feature secrète 🤫
*À révéler prochainement.*

---

## 💡 Idées (non priorisées)

- Export CSV / PDF des tickets
- CSAT : demander satisfaction au demandeur après résolution
- Round-robin d'assignation automatique
- Webhooks sortants (ex: notifier un autre système à la résolution)
- Multi-workspace Slack
- Notifs navigateur (Turbo Streams) quand nouveau ticket
