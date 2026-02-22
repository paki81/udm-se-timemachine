# 🚀 Guida Rapida - Time Machine su UDM SE

Configurazione veloce per usare il tuo UDM SE con disco da 2TB come destinazione Time Machine.

## ⚡ Setup in 5 Minuti

### 1️⃣ Abilita SSH sul UDM SE

1. Vai su **https://192.168.1.1** (o il tuo IP UDM SE)
2. **Settings** → **System** → **Console Settings**
3. Attiva **SSH** e imposta una password

### 2️⃣ Connettiti via SSH

```bash
ssh root@192.168.1.1
# Inserisci la password impostata
```

### 3️⃣ Scarica e prepara gli script

```bash
# Crea directory
mkdir -p /root/udm-timemachine
cd /root/udm-timemachine

# Se hai i file localmente, caricali via SCP:
# scp -r * root@192.168.1.1:/root/udm-timemachine/
```

### 4️⃣ Esegui l'installazione

```bash
# Rendi eseguibili
chmod +x *.sh
chmod +x on-boot-script/*.sh

# Installa
./setup-samba-timemachine.sh
```

**Durante l'installazione ti verrà chiesto:**
- Username (premi INVIO per usare `timemachine`)
- Dimensione massima (premi INVIO per usare 1800GB)
- Password per l'utente (scegline una sicura!)
- Conferma password

### 5️⃣ Rendi persistente (importante!)

```bash
./install-persistent.sh
```

### 6️⃣ Verifica

```bash
./verify-setup.sh
```

Dovresti vedere tutti ✓ verdi.

## 🍎 Connetti il Mac

### Metodo Automatico (più semplice)

1. Apri **Preferenze di Sistema** → **Time Machine**
2. Clicca **"Seleziona disco di backup"**
3. Vedrai apparire **"TimeMachine"** nella lista
4. Selezionalo
5. Inserisci:
   - **Nome**: `timemachine`
   - **Password**: quella scelta prima
6. Fatto! ✅

### Metodo Manuale

1. Apri **Finder**
2. Premi **⌘K** (Cmd+K)
3. Scrivi: `smb://192.168.1.1/TimeMachine`
4. Inserisci credenziali
5. Vai in Time Machine e seleziona il disco

## ❓ Problemi Comuni

### "Non trovo il server"

```bash
# Sul UDM SE
systemctl restart avahi-daemon
systemctl restart smbd
```

### "Privilegi insufficienti"

```bash
# Sul UDM SE
chown -R timemachine:timemachine /mnt/data/timemachine
chmod -R 770 /mnt/data/timemachine
```

### "Dopo aggiornamento non funziona"

```bash
# Sul UDM SE
bash /mnt/data/on_boot.d/20-samba-timemachine.sh
```

## 📊 Comandi Utili

```bash
# Verifica stato
./verify-setup.sh

# Vedi spazio usato
df -h /mnt/data/timemachine

# Vedi log
tail -f /var/log/samba/log.smbd

# Riavvia servizi
systemctl restart smbd avahi-daemon
```

## 🎯 Cosa Succede Dietro le Quinte

1. **Samba** condivide il disco via rete (protocollo SMB3)
2. **Avahi** fa apparire il server come "Time Capsule" su macOS
3. **VFS Fruit** ottimizza per macOS e Time Machine
4. **on_boot.d** mantiene tutto funzionante dopo aggiornamenti

## 💡 Suggerimenti

- ✅ Il backup iniziale può richiedere ore (normale!)
- ✅ Backup incrementali sono veloci (minuti)
- ✅ Lascia il Mac connesso alla rete durante il backup
- ✅ Controlla periodicamente lo spazio disco
- ⚠️ Questo NON sostituisce backup cloud (es. iCloud, Time Machine locale)

## 📱 Info Rapide

**Indirizzo server**: `smb://192.168.1.1/TimeMachine`  
**Username**: `timemachine`  
**Password**: quella che hai scelto  
**Spazio**: fino a 1.8TB (su 2TB totali)  
**Directory**: `/mnt/data/timemachine`

## 🆘 Serve Aiuto?

Leggi la guida completa: `README.md`

O esegui:
```bash
./verify-setup.sh
```

E condividi l'output se qualcosa non funziona.

---

**Fatto!** 🎉 Il tuo Mac ora fa backup automatici sul UDM SE!
