# 🌐 Héberger 2 sites web avec Apache2 (HTTP + HTTPS) sur une VM Ubuntu

> 🎯 **Objectif** : mettre en ligne 2 sites web depuis une VM Ubuntu, accessibles en **HTTP** et en **HTTPS** depuis un autre ordinateur du réseau.
>
> ♻️ Ce dépôt est une **recette** : en quelques commandes, on reconstruit tout depuis une VM vierge.

---

## 📑 Sommaire

1. [Résultat final](#-résultat-final)
2. [Contenu du dépôt](#-contenu-du-dépôt)
3. [Comment ça marche](#-comment-ça-marche)
4. [Prérequis](#-prérequis)
5. [Démarrage rapide](#-démarrage-rapide-5-minutes)
6. [Méthode alternative avec FileZilla](#-méthode-alternative--envoyer-ses-propres-dossiers-avec-filezilla)
7. [Ce que fait le script](#-ce-que-fait-le-script)
8. [Les commandes expliquées](#-les-commandes-expliquées)
9. [Tester les sites](#-tester-les-sites)
10. [Dépannage](#-dépannage)
11. [Sécurité](#-sécurité)
12. [Mettre à jour ce dépôt](#-mettre-à-jour-ce-dépôt)

---

## 🏁 Résultat final

| Site | 🔓 HTTP | 🔒 HTTPS |
|------|---------|----------|
| **Eflyer** | `http://IP_VM` | `https://IP_VM` |
| **johndoe** | `http://IP_VM:8080` | `https://IP_VM:8443` |

> 💡 `IP_VM` est l'adresse IP de la VM, par exemple `192.168.8.128`.
> Deux sites sur une seule IP = **deux ports différents**. Pas besoin de nom de domaine ni de fichier `hosts`.

---

## 📦 Contenu du dépôt

```text
apache2-vm-hebergement/
├── 📖 README.md     ← ce fichier : la documentation
├── ⚙️ install.sh    ← le script qui installe et configure tout
├── 🙈 .gitignore    ← empêche de publier clés et mots de passe
└── 📁 sites/
    ├── Eflyer/      ← site n°1 (HTML, CSS, JS, images)
    └── johndoe/     ← site n°2 (HTML, CSS, images)
```

---

## 🧠 Comment ça marche

```text
  💻 Machine physique                    🖥️ VM Ubuntu
 ┌───────────────────┐                ┌──────────────────────────┐
 │  🦊 Navigateur    │ ── HTTP/S ───▶ │  🪶 Apache2              │
 │                   │                │   ├─ :80   / :443  Eflyer│
 │  📤 FileZilla     │ ── SFTP :22 ─▶ │   └─ :8080 / :8443 johndoe│
 └───────────────────┘                │  🔑 SSH (port 22)        │
                                      └──────────────────────────┘
```

- 🪶 **Apache2** : le serveur web qui affiche les pages.
- 🔑 **SSH / SFTP** : permet d'envoyer des fichiers vers la VM de façon sécurisée.
- 🔐 **Certificat auto-signé** : permet le HTTPS sans nom de domaine public.
- 🚪 **Ports** : une même IP peut proposer plusieurs « portes ». Chaque site utilise la sienne.

---

## 🧰 Prérequis

- 🖥️ Une VM **Ubuntu** (VMware, VirtualBox…), avec un accès réseau depuis la machine physique
  - VMware : mode **Bridged** ou **NAT** accessible depuis l'hôte
  - VirtualBox : mode **Accès par pont**
- 🌍 Un accès Internet sur la VM (pour `apt` et `git`)
- 👤 Un utilisateur avec les droits `sudo` (dans cet exemple : `cis`)

---

## 🚀 Démarrage rapide (5 minutes)

Tout se fait dans le **terminal de la VM**.

### 1️⃣ Installer git

```bash
sudo apt update && sudo apt install -y git
```

### 2️⃣ Récupérer le projet

```bash
git clone https://github.com/cis-debug/apache2-vm-hebergement.git
cd apache2-vm-hebergement
```

### 3️⃣ Copier les sites dans le dossier personnel

Le script va chercher les sites dans `~` (ton dossier personnel).

```bash
cp -r sites/Eflyer sites/johndoe ~/
```

### 4️⃣ Lancer le script

```bash
bash install.sh
```

⏱️ Compte 1 à 2 minutes. Le mot de passe `sudo` est demandé au début.
À la fin, tu vois `=== TERMINÉ ===` avec les adresses des deux sites. ✅

### 5️⃣ Trouver l'IP de la VM

```bash
hostname -I
```

Prends la **première** adresse affichée, puis passe à [Tester les sites](#-tester-les-sites).

> 🔒 Si le dépôt est **privé**, `git clone` demande ton pseudo GitHub et un **token** (pas ton mot de passe).

---

## 📤 Méthode alternative : envoyer ses propres dossiers avec FileZilla

Utile pour héberger **tes** sites plutôt que ceux du dépôt.

### 1️⃣ Installer SSH sur la VM

```bash
sudo apt update && sudo apt install -y openssh-server && sudo systemctl enable --now ssh
```

### 2️⃣ Récupérer l'IP de la VM

```bash
hostname -I
```

> ⚠️ L'IP peut changer après un redémarrage ou un retour au snapshot (DHCP).

### 3️⃣ Se connecter avec FileZilla (machine physique)

| Champ | Valeur |
|-------|--------|
| **Hôte** | `sftp://IP_DE_LA_VM` |
| **Identifiant** | ton utilisateur Ubuntu (ex : `cis`) |
| **Mot de passe** | son mot de passe |
| **Port** | `22` |

### 4️⃣ Envoyer les dossiers

1. 📂 **Gauche** : le dossier de ta machine physique qui contient tes sites
2. 📂 **Droite** : `/home/ton_user/`
3. 🖱️ Glisse les dossiers de gauche vers la droite

### 5️⃣ Vérifier, puis lancer le script

```bash
ls ~
```

Tu dois voir tes dossiers. Si leurs noms diffèrent de `Eflyer` et `johndoe`, modifie `SITE1` et `SITE2` en haut de `install.sh`, puis :

```bash
bash install.sh
```

> 💡 **SFTP ≠ FTP** : FileZilla utilise SFTP, qui passe par SSH (port 22). Le serveur `vsftpd` n'est **pas** nécessaire pour ce transfert.

---

## 🔎 Ce que fait le script

| # | Étape | Explication |
|---|-------|-------------|
| 1 | 📦 Installation | SSH, Apache2, vsftpd, curl, openssl |
| 2 | 🔧 vsftpd | Autorise les utilisateurs locaux et l'écriture |
| 3 | ✅ Vérification | Contrôle que les 2 dossiers sont bien dans `~` |
| 4 | 📂 Déploiement | Déplace les sites dans `/var/www/` et règle les droits |
| 5 | 🔌 Ports | Ajoute `Listen 8080` et `Listen 8443` à Apache |
| 6 | 🔐 Certificat | Crée un certificat HTTPS auto-signé (365 jours) |
| 7 | 📝 VirtualHosts | Crée 4 fichiers de config : 2 sites × (HTTP + HTTPS) |
| 8 | 🚦 Activation | Active les sites, teste la config, redémarre Apache, ouvre le pare-feu |

> ♻️ Le script peut être relancé sans risque. Il **remplace** `/var/www/Eflyer` et `/var/www/johndoe` à chaque fois.

---

## 📚 Les commandes expliquées

| Commande | Rôle |
|----------|------|
| `apt update` | 🔄 Met à jour la liste des paquets disponibles |
| `apt install -y` | 📦 Installe un programme (`-y` = répond « oui » automatiquement) |
| `systemctl enable --now` | ▶️ Démarre un service maintenant **et** à chaque démarrage |
| `systemctl restart apache2` | 🔄 Redémarre Apache pour appliquer les changements |
| `hostname -I` | 🔍 Affiche l'IP de la machine |
| `mv` / `cp -r` | 📦 Déplace / copie un dossier |
| `chown -R www-data:www-data` | 👤 Donne les fichiers à Apache (utilisateur `www-data`) |
| `chmod 755` / `644` | 🔐 Droits des dossiers / des fichiers |
| `a2enmod ssl` | 🔒 Active le module HTTPS d'Apache |
| `a2ensite` / `a2dissite` | ✅ / ❌ Active / désactive un site |
| `apache2ctl configtest` | 🩺 Vérifie la configuration (doit afficher `Syntax OK`) |
| `openssl req -x509 ...` | 📜 Crée un certificat auto-signé |
| `curl -I http://localhost` | 🧪 Teste Apache depuis la VM (`200 OK` = tout va bien) |

---

## 🎉 Tester les sites

Sur la **machine physique**, dans le navigateur :

- 🔓 `http://IP_VM` → **Eflyer**
- 🔓 `http://IP_VM:8080` → **johndoe**
- 🔒 `https://IP_VM` → **Eflyer**
- 🔒 `https://IP_VM:8443` → **johndoe**

### ⚠️ Avertissement en HTTPS

Le navigateur affiche **« Attention : risque probable de sécurité »**. C'est **normal** : le certificat est auto-signé, donc le navigateur ne connaît pas son émetteur. La connexion est bien chiffrée.

👉 Clique sur **Avancé…** puis **Accepter le risque et poursuivre** (une fois par adresse).

### 🧪 Test rapide depuis la VM

```bash
curl -I http://localhost
curl -I http://localhost:8080
curl -kI https://localhost
curl -kI https://localhost:8443
```

Chaque commande doit afficher `HTTP/1.1 200 OK`.

---

## 🆘 Dépannage

| Problème | Solution |
|----------|----------|
| 🚫 FileZilla ne se connecte pas | Vérifie l'IP (`hostname -I`), le préfixe `sftp://` et le port `22` |
| 🔌 SSH inactif | `sudo systemctl start ssh` puis `systemctl status ssh` |
| 🌍 Site inaccessible depuis la machine physique | Vérifie le mode réseau de la VM et le pare-feu (`sudo ufw status`) |
| 🔒 Erreur 403 Forbidden | Vérifie les droits : `ls -l /var/www/` |
| 📄 Page Apache par défaut | Vérifie que `000-default` est désactivé : `ls /etc/apache2/sites-enabled/` |
| ❓ `ERREUR : introuvable` dans le script | Les dossiers ne sont pas dans `~` : voir l'étape 3 du démarrage rapide |
| 🔐 Avertissement HTTPS après un changement d'IP | Supprime l'ancien certificat puis relance le script (voir ci-dessous) |
| 🔍 Voir les erreurs Apache | `sudo tail -20 /var/log/apache2/error.log` |
| 🩺 Vérifier la config Apache | `sudo apache2ctl configtest` |

### 🔁 Régénérer le certificat (si l'IP a changé)

```bash
sudo rm /etc/ssl/certs/apache-selfsigned.crt /etc/ssl/private/apache-selfsigned.key
bash install.sh
```

---

## 🔐 Sécurité

- 🔑 **Ne publie jamais** de clé privée (`.key`), de certificat, ni de token GitHub. Le `.gitignore` protège contre les oublis.
- 🏠 Ne lance **jamais** `git init` dans ton dossier personnel (`~`) : il contient `.ssh/` et `.bash_history`.
- 📜 Le certificat **auto-signé** chiffre la connexion, mais n'est pas reconnu par les navigateurs. Pour un vrai site public, utilise **Let's Encrypt** avec un nom de domaine.
- 📡 `vsftpd` = FTP **non chiffré**. Pour transférer des fichiers, préfère SFTP (port 22).
- 🔒 Pour pousser sur GitHub en HTTPS, utilise un **token personnel** (Settings → Developer settings → Personal access tokens), jamais ton mot de passe.

---

## 🔄 Mettre à jour ce dépôt

Après une modification (README, script, sites) :

```bash
cd ~/apache2-vm-hebergement
git status                          # 👀 voir ce qui a changé
git add .                           # 📦 préparer les changements
git commit -m "Description du changement"   # 💾 enregistrer
git push                            # 🚀 envoyer sur GitHub
```

| Commande | Rôle |
|----------|------|
| `git status` | 👀 Liste les fichiers modifiés |
| `git add .` | 📦 Prépare tous les changements **du dossier courant** |
| `git commit -m "..."` | 💾 Enregistre une version, avec un message qui la décrit |
| `git push` | 🚀 Envoie sur GitHub (pseudo + token demandés) |

> ⚠️ Vérifie toujours que tu es dans `~/apache2-vm-hebergement` avant un `git add .`.

---

✨ *Apache2 + Ubuntu + OpenSSL + Git*
