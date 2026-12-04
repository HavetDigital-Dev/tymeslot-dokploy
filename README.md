# Tymeslot — Dokploy

Plateforme open source de prise de rendez-vous (self-host), sync Outlook.

Repo de déploiement : image officielle `luka1thb/tymeslot` + Compose prêt Dokploy.

## 1) Ce que tu dois faire (checklist)

### A. DNS
Crée un enregistrement **A** (ou CNAME) :

```text
agenda.hdorbite.com  →  IP de ton serveur Dokploy
```

(Remplace le sous-domaine si tu en choisis un autre.)

### B. Déployer sur Dokploy
1. Nouveau service **Compose** depuis ce repo Git  
2. Variables d’environnement (minimum) :

```env
SECRET_KEY_BASE=<génère une longue clé>
PHX_HOST=agenda.hdorbite.com
DATA_ENCRYPTION_KEY=<génère une clé et NE LA CHANGE PLUS>
REGISTRATION_ENABLED=true
```

3. Domaine Dokploy :
   - Host : `agenda.hdorbite.com`
   - Service : `tymeslot`
   - Container Port : `4000`
   - HTTPS : ON  
4. Deploy

### C. Créer ton compte admin
1. Ouvre `https://agenda.hdorbite.com`  
2. Inscris-toi avec ton email / mot de passe — **pas de mail de confirmation** (auto-verify au démarrage)  
3. Connecte-toi tout de suite. Le 1er compte est admin automatiquement. Sinon :

```bash
bin/tymeslot rpc 'Tymeslot.Release.promote_admin("TON_EMAIL")'
```

### D. Connecter Outlook (Azure)
1. Va sur [https://entra.microsoft.com](https://entra.microsoft.com)  
2. **Applications** → **App registrations** → **New registration**  
3. Nom : `Tymeslot`  
4. Types de comptes : **Accounts in any organizational directory and personal Microsoft accounts**  
5. Redirect URI (Web) :
   - `https://agenda.hdorbite.com/auth/outlook/calendar/callback`
   - (optionnel Teams) `https://agenda.hdorbite.com/auth/teams/video/callback`  
6. **Certificates & secrets** → crée un secret → copie la **Value**  
7. **API permissions** → Microsoft Graph → Delegated :
   - `User.Read`
   - `Calendars.ReadWrite`
   - `offline_access`
   - `openid`
   - `profile`  
8. Dans Dokploy, ajoute :

```env
OUTLOOK_CLIENT_ID=<Application (client) ID>
OUTLOOK_CLIENT_SECRET=<secret Value>
OUTLOOK_STATE_SECRET=<random hex 32>
```

9. Redeploy  
10. Dans Tymeslot → Settings / Integrations → connecte **Outlook**

### E. Créer un type de rendez-vous
1. Crée un meeting type (ex. 30 min)  
2. Définis tes horaires de dispo  
3. Copie le lien public de réservation  
4. Partage-le, ou emballe-le dans `rdv.hdorbite.com`

## 2) Générer les secrets (Windows PowerShell)

```powershell
function RandB64($n) {
  $b = New-Object byte[] $n
  [System.Security.Cryptography.RandomNumberGenerator]::Create().GetBytes($b)
  [Convert]::ToBase64String($b)
}
function RandHex($n) {
  $b = New-Object byte[] $n
  [System.Security.Cryptography.RandomNumberGenerator]::Create().GetBytes($b)
  ($b | ForEach-Object { $_.ToString('x2') }) -join ''
}
"SECRET_KEY_BASE=$(RandB64 64)"
"DATA_ENCRYPTION_KEY=$(RandB64 48)"
"OUTLOOK_STATE_SECRET=$(RandHex 32)"
```

## Docs officielles
- Docker : https://tymeslot.app/docs/docker  
- Outlook OAuth : https://tymeslot.app/docs/microsoft-oauth  
- Env : https://tymeslot.app/docs/env-reference  
