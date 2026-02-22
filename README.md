# UDM SE - Configurazione Time Machine con Samba

Guida completa per configurare il tuo **UniFi Dream Machine SE** con storage da 2TB come destinazione di backup **Time Machine** ottimizzata per macOS.

## 📋 Indice

- [Caratteristiche](#caratteristiche)
- [Requisiti](#requisiti)
- [Installazione Rapida](#installazione-rapida)
- [Installazione Dettagliata](#installazione-dettagliata)
- [Configurazione Persistente](#configurazione-persistente)
- [Verifica Setup](#verifica-setup)
- [Connessione da macOS](#connessione-da-macos)
- [Troubleshooting](#troubleshooting)
- [Manutenzione](#manutenzione)

## ✨ Caratteristiche

- ✅ **Configurazione ottimizzata** per Time Machine con moduli VFS fruit
- ✅ **Discovery automatico** tramite Avahi/mDNS (appare come Time Capsule)
- ✅ **Persistenza** attraverso aggiornamenti firmware UDM SE
- ✅ **Sicurezza** con autenticazione utente e permessi dedicati
- ✅ **Limite dimensione** configurabile per il backup
- ✅ **Compatibilità** testata con macOS Ventura, Sonoma e successivi
- ✅ **Protocollo SMB3** per massime prestazioni e sicurezza

## 📦 Requisiti

### Hardware
- UniFi Dream Machine SE (UDM SE)
- Hard disk SATA da 2TB installato nello slot interno
- Rete locale funzionante

### Software
- UDM SE con firmware aggiornato (testato su UniFi OS 3.x+)
- Accesso SSH abilitato sul UDM SE
- Mac con macOS 10.15 (Catalina) o successivo

### Conoscenze
- Accesso SSH di base
- Utilizzo terminale Linux

## 🚀 Installazione Rapida

### 1. Abilita SSH sul UDM SE

1. Accedi all'interfaccia web UniFi (https://192.168.1.1 o il tuo IP)
2. Vai su **Settings** > **System** > **Console Settings**
3. Abilita **SSH** e imposta una password

### 2. Connettiti via SSH

```bash
ssh root@<IP_UDM_SE>
# Esempio: ssh root@192.168.1.1
```

### 3. Scarica gli script

```bash
# Crea directory di lavoro
mkdir -p /root/udm-timemachine
cd /root/udm-timemachine

# Scarica gli script (se hai git)
# git clone <repository-url> .

# Oppure copia manualmente i file via SCP
```

### 4. Esegui l'installazione

```bash
# Rendi eseguibili gli script
chmod +x *.sh
chmod +x on-boot-script/*.sh

# Esegui lo script di setup principale
./setup-samba-timemachine.sh
```

Lo script ti chiederà:
- **Username** per Time Machine (default: `timemachine`)
- **Password** per l'utente Samba
- **Dimensione massima** backup (default: 1800G su 2TB)

### 5. Installa la persistenza (IMPORTANTE!)

```bash
# Rende la configurazione persistente agli aggiornamenti
./install-persistent.sh
```

### 6. Verifica l'installazione

```bash
./verify-setup.sh
```

## 📖 Installazione Dettagliata

### Cosa fa lo script di setup

1. **Installa Samba e Avahi** se non presenti
2. **Crea utente e gruppo** dedicati per Time Machine
3. **Configura Samba** con ottimizzazioni per macOS:
   - Moduli VFS fruit per compatibilità Apple
   - Protocollo SMB3
   - Extended attributes
   - Durable handles
4. **Configura Avahi** per discovery automatico
5. **Crea directory** `/mnt/data/timemachine` con permessi corretti
6. **Avvia servizi** Samba e Avahi

### Struttura file creati

```
/etc/samba/
├── smb.conf                    # Configurazione Samba principale
└── smb.conf.backup.*          # Backup automatico

/etc/avahi/services/
└── samba-timemachine.service  # Configurazione discovery mDNS

/mnt/data/
├── timemachine/               # Directory backup Time Machine
├── on_boot.d/
│   └── 20-samba-timemachine.sh  # Script eseguito ad ogni boot
└── samba-backup/
    ├── smb.conf               # Backup configurazione
    ├── samba-timemachine.service
    └── on-boot.log           # Log script on-boot
```

## 🔒 Configurazione Persistente

Il UDM SE ripristina alcune configurazioni dopo gli aggiornamenti firmware. Per mantenere la configurazione Time Machine:

### Sistema on_boot.d

Lo script `install-persistent.sh` installa:

1. **on_boot.d framework** - Sistema di script eseguiti ad ogni avvio
2. **Script di ripristino** - Ricrea configurazione Samba/Avahi se necessario
3. **Backup in /mnt/data** - Area persistente del UDM SE

### Verifica persistenza

Dopo un riavvio del UDM SE:

```bash
# Controlla log on-boot
cat /mnt/data/samba-backup/on-boot.log

# Verifica configurazione
./verify-setup.sh
```

## 🍎 Connessione da macOS

### Metodo 1: Discovery Automatico (Consigliato)

1. Apri **Preferenze di Sistema** > **Time Machine**
2. Clicca su **Seleziona disco di backup**
3. Il server dovrebbe apparire automaticamente come **"TimeMachine"**
4. Selezionalo e inserisci le credenziali:
   - **Nome utente**: `timemachine` (o quello scelto)
   - **Password**: quella impostata durante il setup
5. Clicca su **Connetti**

### Metodo 2: Connessione Manuale

1. Apri **Finder**
2. Premi **⌘ + K** (Cmd + K)
3. Inserisci: `smb://<IP_UDM_SE>/TimeMachine`
   - Esempio: `smb://192.168.1.1/TimeMachine`
4. Inserisci le credenziali
5. Vai in **Time Machine** e seleziona il volume montato

### Metodo 3: Da Terminale

```bash
# Monta la condivisione
mkdir -p ~/TimeMachine
mount -t smbfs //timemachine@<IP_UDM_SE>/TimeMachine ~/TimeMachine

# Configura Time Machine
tmutil setdestination ~/TimeMachine
```

## 🔧 Troubleshooting

### Time Machine non trova il server

**Problema**: Il server non appare nella lista Time Machine

**Soluzioni**:
```bash
# Sul UDM SE, verifica Avahi
systemctl status avahi-daemon
systemctl restart avahi-daemon

# Verifica configurazione
cat /etc/avahi/services/samba-timemachine.service

# Sul Mac, forza refresh discovery
dns-sd -B _smb._tcp
dns-sd -B _adisk._tcp
```

### Errore "Privilegi insufficienti"

**Problema**: "You do not have the necessary read, write and append privileges"

**Soluzioni**:
```bash
# Sul UDM SE, verifica permessi
ls -la /mnt/data/timemachine

# Correggi permessi
chown -R timemachine:timemachine /mnt/data/timemachine
chmod -R 770 /mnt/data/timemachine

# Verifica utente Samba
pdbedit -L
```

### Backup molto lento

**Problema**: Backup Time Machine estremamente lento

**Soluzioni**:
```bash
# Verifica versione protocollo
smbstatus

# Assicurati che SMB3 sia attivo
grep "server max protocol" /etc/samba/smb.conf

# Sul Mac, verifica protocollo usato
smbutil statshares -a
```

### Configurazione persa dopo aggiornamento

**Problema**: Dopo aggiornamento firmware la configurazione non funziona

**Soluzioni**:
```bash
# Verifica script on-boot
ls -la /mnt/data/on_boot.d/20-samba-timemachine.sh

# Esegui manualmente
bash /mnt/data/on_boot.d/20-samba-timemachine.sh

# Verifica log
cat /mnt/data/samba-backup/on-boot.log

# Reinstalla se necessario
./install-persistent.sh
```

### Errore "Backup disk image could not be created"

**Problema**: Time Machine non riesce a creare l'immagine di backup

**Soluzioni**:
```bash
# Verifica fruit:posix_rename
grep "posix_rename" /etc/samba/smb.conf

# Deve essere: fruit:posix_rename = yes

# Se mancante, aggiungi e riavvia
systemctl restart smbd
```

### Porta 445 già in uso

**Problema**: Samba non si avvia, porta 445 occupata

**Soluzioni**:
```bash
# Verifica cosa usa la porta
netstat -tlnp | grep :445

# Se è un altro processo Samba
killall smbd
systemctl restart smbd
```

## 🛠 Manutenzione

### Verifica spazio disco

```bash
# Spazio totale e usato
df -h /mnt/data/timemachine

# Dimensione backup Time Machine
du -sh /mnt/data/timemachine/*
```

### Verifica log Samba

```bash
# Log generale
tail -f /var/log/samba/log.smbd

# Log specifico client
tail -f /var/log/samba/log.<IP_MAC>
```

### Backup manuale configurazione

```bash
# Backup completo
tar -czf /mnt/data/samba-backup-$(date +%Y%m%d).tar.gz \
  /etc/samba/smb.conf \
  /etc/avahi/services/samba-timemachine.service \
  /mnt/data/on_boot.d/20-samba-timemachine.sh
```

### Cambio password utente

```bash
# Cambia password Samba
smbpasswd timemachine

# Aggiorna backup
cp /etc/samba/smb.conf /mnt/data/samba-backup/
```

### Aumentare dimensione massima backup

```bash
# Modifica smb.conf
vi /etc/samba/smb.conf

# Trova e modifica:
# fruit:time machine max size = 1800G
# Cambia in (esempio 2TB):
# fruit:time machine max size = 2000G

# Riavvia Samba
systemctl restart smbd

# Aggiorna backup
cp /etc/samba/smb.conf /mnt/data/samba-backup/
```

### Rimozione completa

```bash
# Ferma servizi
systemctl stop smbd nmbd avahi-daemon

# Rimuovi configurazioni
rm -f /etc/samba/smb.conf
rm -f /etc/avahi/services/samba-timemachine.service
rm -f /mnt/data/on_boot.d/20-samba-timemachine.sh

# Rimuovi utente
smbpasswd -x timemachine
userdel timemachine
groupdel timemachine

# Rimuovi dati (ATTENZIONE: cancella i backup!)
# rm -rf /mnt/data/timemachine
```

## 📊 Informazioni Tecniche

### Configurazione Samba

La configurazione utilizza:
- **VFS modules**: `catia fruit streams_xattr`
- **Protocollo**: SMB2_02 - SMB3
- **Extended attributes**: Abilitati per metadata macOS
- **Durable handles**: Per resilienza connessioni
- **Posix rename**: Necessario per Time Machine

### Configurazione Avahi

Annuncia tre servizi mDNS:
- `_smb._tcp`: Servizio SMB standard
- `_device-info._tcp`: Identifica come Time Capsule
- `_adisk._tcp`: Annuncio specifico Time Machine

### Prestazioni

Con configurazione ottimale:
- **Backup iniziale**: ~50-100 GB/ora (dipende da rete)
- **Backup incrementali**: Pochi minuti
- **CPU UDM SE**: <10% durante backup
- **Rete**: Limitato da Gigabit Ethernet (~125 MB/s teorici)

## 🔗 Risorse

### Documentazione Ufficiale
- [Samba VFS Fruit](https://www.samba.org/samba/docs/current/man-html/vfs_fruit.8.html)
- [Samba Wiki - macOS](https://wiki.samba.org/index.php/Configure_Samba_to_Work_Better_with_Mac_OS_X)
- [UniFi OS Utilities](https://github.com/unifi-utilities/unifios-utilities)

### Community
- [Ubiquiti Community](https://community.ui.com/)
- [r/Ubiquiti](https://www.reddit.com/r/Ubiquiti/)
- [UniFi Discord](https://discord.gg/ubiquiti)

## 📝 Note

- **Backup ridondante**: Time Machine su UDM SE non sostituisce backup cloud
- **Prestazioni**: Backup via rete più lento di disco locale
- **Sicurezza**: Mantieni firmware UDM SE aggiornato
- **Spazio**: Monitora spazio disco regolarmente

## 🆘 Supporto

Se riscontri problemi:

1. Esegui `./verify-setup.sh` e condividi l'output
2. Controlla log: `/mnt/data/samba-backup/on-boot.log`
3. Verifica log Samba: `/var/log/samba/log.smbd`
4. Testa connettività: `smbclient -L localhost -U timemachine`

## 📜 Licenza

Questo progetto è fornito "as-is" senza garanzie. Usalo a tuo rischio.

## 🙏 Crediti

Basato su:
- [unifios-utilities](https://github.com/unifi-utilities/unifios-utilities)
- Guide community Ubiquiti
- Documentazione Samba ufficiale

---

**Versione**: 1.0  
**Data**: Novembre 2024  
**Compatibilità**: UDM SE con UniFi OS 3.x+
