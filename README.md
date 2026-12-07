# CROUS Bot – logements CROUS Paris → Discord

Surveille les logements CROUS disponibles sur **trouverunlogement.lescrous.fr** (le site de réservation
accessible depuis messervices.etudiant.gouv.fr) et envoie une notification Discord dès qu'un nouveau
logement apparaît à Paris (ou dans les autres zones que tu actives).

Pas besoin de compte MSE : la recherche de logements est publique.

## Installation

```
pip install -r requirements.txt
```

## Configuration Discord

1. Sur ton serveur Discord : **Paramètres du salon → Intégrations → Webhooks → Nouveau webhook**.
2. Copie l'URL du webhook.
3. Ouvre `config.json` et colle-la dans `discord_webhook_url`.
4. Teste : `python crous_bot.py --test`

## Options de `config.json`

| Clé | Rôle |
|---|---|
| `interval_seconds` | Délai entre deux vérifications (min 30 s, défaut 120 s) |
| `mention` | `@everyone`, `@here`, `<@ID_UTILISATEUR>` ou `""` pour aucune mention |
| `max_rent_eur` | Loyer max en € (ex. `600`), ou `null` pour tout recevoir |
| `zones` | Zones surveillées. Mets `"enabled": true` pour activer la petite couronne ou l'Île-de-France |
| `postal_code_prefixes` | Filtre par code postal (ex. `["75"]` = Paris intra-muros uniquement) |

## Lancement

```
python crous_bot.py          # tourne en continu
python crous_bot.py --once   # une seule vérification
```

Ou double-clic sur `start.bat`. Les logs sont écrits dans `crous_bot.log`.

Au premier lancement, tous les logements déjà en ligne sont envoyés ; ensuite seulement les nouveaux.
Un logement qui disparaît puis réapparaît est re-notifié.

### Lancer automatiquement au démarrage de Windows

`Win + R` → `shell:startup` → place un raccourci vers `start.bat` dans ce dossier.

---

## ☁️ Héberger le bot en ligne (24h/24, sans ton PC)

En ligne, la configuration passe par des **variables d'environnement** (pas besoin de `config.json`) :

| Variable | Exemple |
|---|---|
| `DISCORD_WEBHOOK_URL` | `https://discord.com/api/webhooks/...` (obligatoire) |
| `INTERVAL_SECONDS` | `120` |
| `MENTION` | `@everyone` |
| `MAX_RENT_EUR` | `600` (facultatif) |
| `ZONES` | `Paris;Guyancourt;Grenoble;Saclay;Sud 92;Rambouillet` (défaut) ou `Paris;Grenoble;Petite couronne;Ile-de-France` |
| `DATA_DIR` | dossier persistant pour l'historique (`/data` dans Docker) |

> Choisis toujours une région **Europe** (Paris/Francfort/Amsterdam) : le site du CROUS peut bloquer certaines IP hors d'Europe.

### 🆓 Option gratuite 1 — GitHub Actions (sans carte bancaire, le plus rapide à mettre en place)

GitHub lance le bot toutes les ~5 minutes sur ses serveurs. Rien à installer.

1. Crée un compte sur https://github.com puis un **nouveau dépôt public** (public = minutes illimitées ;
   en privé, le quota gratuit de 2000 min/mois serait dépassé en ~1 semaine). Ton webhook reste secret.
2. Envoie le dossier dedans (depuis ce dossier) :
   ```
   git init -b main
   git add .
   git commit -m "CROUS bot"
   git remote add origin https://github.com/<ton-pseudo>/<ton-depot>.git
   git push -u origin main
   ```
   (`config.json`, `.env` et les logs sont exclus automatiquement.)
3. Sur GitHub : **Settings → Secrets and variables → Actions → New repository secret**
   - Nom : `DISCORD_WEBHOOK_URL` — Valeur : l'URL de ton webhook.
   - (facultatif) onglet **Variables** : `ZONES` (ex. `Paris;Petite couronne`), `MENTION`, `MAX_RENT_EUR`.
4. Onglet **Actions** → active les workflows → **CROUS Bot → Run workflow** pour un premier test.
   Un job vert = OK. Un job rouge = clique dessus pour voir l'erreur.

Limites : délai de 5 à 15 min entre deux vérifications (GitHub retarde parfois les tâches planifiées),
et les serveurs GitHub sont aux USA (si le CROUS les bloque, le job sera rouge → passe à l'option 2).

#### ⚡ Garantir une vérification toutes les 5 min avec GitHub (gratuit, sans carte)

Les tâches planifiées de GitHub sont souvent en retard, mais un lancement **déclenché de l'extérieur**
démarre tout de suite (~30-40 s). On utilise donc le site gratuit **cron-job.org** pour lancer le bot toutes les 5 min (plus souvent, GitHub risque de limiter le workflow) :

1. GitHub → photo de profil → **Settings → Developer settings → Personal access tokens → Fine-grained tokens → Generate new token**
   - *Repository access* : **Only select repositories** → ton dépôt du bot
   - *Permissions* → **Actions : Read and write**
   - Expiration : la plus longue possible (et note la date pour le renouveler).
   - Copie le token (`github_pat_...`).
2. Crée un compte sur https://cron-job.org → **Create cronjob** :
   - URL : `https://api.github.com/repos/<ton-pseudo>/<ton-depot>/actions/workflows/crous.yml/dispatches`
   - Planning : **toutes les 5 minutes**
   - Onglet **Advanced** :
     - Méthode : **POST**
     - Headers :
       - `Authorization` : `Bearer github_pat_...`
       - `Accept` : `application/vnd.github+json`
       - `Content-Type` : `application/json`
     - Body : `{"ref":"main"}`
3. Enregistre puis clique sur **Test run** : la réponse doit être **204**, et un job apparaît dans l'onglet Actions de GitHub.

Le planning GitHub `*/5` reste actif en secours si cron-job.org est en panne.

### 🆓 Option gratuite 2 — Oracle Cloud « Always Free » (vrai serveur 24h/24, vérification toutes les 2 min)

1. Inscription sur https://www.oracle.com/cloud/free/ — choisis la région **France Central (Paris)**.
   Une carte bancaire est demandée pour vérifier l'identité, mais rien n'est débité tant que tu restes
   sur les ressources « Always Free ».
2. **Create a VM instance** : image *Ubuntu*, forme *VM.Standard.E2.1.Micro* (Always Free),
   télécharge la clé SSH proposée.
3. Connecte-toi : `ssh -i ta-cle.key ubuntu@<IP-du-serveur>`
4. Sur le serveur :
   ```
   git clone https://github.com/<ton-pseudo>/<ton-depot>.git crous-scraper
   cd crous-scraper && bash deploy/install_vps.sh
   ```
   (Si tu passes par l'option 2, désactive le workflow GitHub : Actions → CROUS Bot → ⋯ → Disable workflow.)

### Option payante A — Railway (le plus simple, ~5 $/mois, crédit d'essai offert)

1. Mets le dossier sur un dépôt GitHub **privé** (sans `config.json` ni `.env`, déjà exclus par `.gitignore`).
2. Sur https://railway.app → **New Project → Deploy from GitHub repo** → choisis le dépôt (le `Dockerfile` est détecté tout seul).
3. Onglet **Variables** : ajoute `DISCORD_WEBHOOK_URL` (et les autres si besoin).
4. Clic droit sur le service → **Attach Volume**, point de montage : `/data` (sinon l'historique est perdu à chaque redéploiement et tu reçois de nouveau tous les logements en ligne).
5. Onglet **Settings → Region** : Europe. C'est tout, les logs sont visibles dans l'onglet **Deployments**.

### Option B — Serveur Linux / VPS (gratuit avec Oracle Cloud « Always Free », ou ~4 €/mois chez Hetzner, OVH…)

```bash
# sur le serveur
git clone <ton-depot> crous-scraper   # ou envoie le dossier avec scp
cd crous-scraper
bash deploy/install_vps.sh            # demande l'URL du webhook, installe et démarre le service
journalctl -u crous-bot -f            # voir les logs
sudo systemctl restart crous-bot      # après une modif de .env
```

Le bot redémarre automatiquement en cas de crash ou de redémarrage du serveur.

### Option C — Docker (n'importe quel serveur avec Docker)

```bash
cp .env.example .env    # puis mets ton webhook dedans
docker compose up -d --build
docker compose logs -f
```
