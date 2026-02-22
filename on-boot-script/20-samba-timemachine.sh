#!/bin/bash
#
# Script on-boot per UDM SE - Mantiene configurazione Samba Time Machine
# Posizionare in: /mnt/data/on_boot.d/20-samba-timemachine.sh
# Questo script viene eseguito ad ogni riavvio del UDM SE per mantenere
# la configurazione Samba persistente anche dopo aggiornamenti firmware
#

SAMBA_CONF="/etc/samba/smb.conf"
SAMBA_BACKUP="/data/samba-backup/smb.conf"
AVAHI_SERVICE="/etc/avahi/services/samba-timemachine.service"
AVAHI_BACKUP="/data/samba-backup/samba-timemachine.service"
LOG_FILE="/data/samba-backup/on-boot.log"

# Crea directory di backup se non esiste
mkdir -p /data/samba-backup

# Funzione di log
log() {
    echo "[$(date '+%Y-%m-%d %H:%M:%S')] $1" | tee -a "$LOG_FILE"
}

log "=== Avvio script on-boot Samba Time Machine ==="

# Attendi la connessione a Internet (necessaria dopo un aggiornamento firmware)
wait_for_internet() {
    local max_attempts=30
    local attempt=1
    log "Verifica connessione internet..."
    while ! ping -c 1 -W 2 debian.org &> /dev/null; do
        if [ $attempt -ge $max_attempts ]; then
            log "ERRORE: Nessuna connessione internet dopo 60 secondi. Impossibile installare pacchetti."
            return 1
        fi
        sleep 2
        attempt=$((attempt+1))
    done
    log "Connessione internet attiva."
    return 0
}

# Verifica se Samba è installato
if ! command -v smbd &> /dev/null; then
    log "Samba non installato (probabile aggiornamento firmware), installazione in corso..."
    if wait_for_internet; then
        apt-get update -qq
        apt-get install -y samba samba-common-bin
    fi
fi

# Verifica se Avahi è installato
if ! command -v avahi-daemon &> /dev/null; then
    log "Avahi non installato, installazione in corso..."
    if wait_for_internet; then
        apt-get install -y avahi-daemon avahi-utils
    fi
fi

# Ripristina database utenti Samba (passdb.tdb) se il backup esiste
if [ -f "/data/samba-backup/passdb.tdb" ]; then
    log "Ripristino database utenti Samba..."
    mkdir -p /var/lib/samba/private
    cp /data/samba-backup/passdb.tdb /var/lib/samba/private/
    cp /data/samba-backup/secrets.tdb /var/lib/samba/private/ 2>/dev/null || true
fi

# Ripristina configurazione Samba se il backup esiste
if [ -f "$SAMBA_BACKUP" ]; then
    log "Ripristino configurazione Samba da backup..."
    
    # Verifica se la configurazione Time Machine è presente
    if ! grep -q "\[TimeMachine\]" "$SAMBA_CONF" 2>/dev/null; then
        log "Configurazione Time Machine mancante, ripristino da backup..."
        
        # Copia direttamente il file di backup completo
        cp "$SAMBA_BACKUP" "$SAMBA_CONF"
        log "Configurazione smb.conf ripristinata dal backup"
    else
        log "Configurazione Time Machine già presente"
    fi
else
    log "ATTENZIONE: Backup configurazione Samba non trovato in $SAMBA_BACKUP"
    log "Eseguire prima lo script di setup principale"
fi

# Ripristina configurazione Avahi
if [ -f "$AVAHI_BACKUP" ]; then
    if [ ! -f "$AVAHI_SERVICE" ]; then
        log "Ripristino configurazione Avahi..."
        mkdir -p /etc/avahi/services
        cp "$AVAHI_BACKUP" "$AVAHI_SERVICE"
    else
        log "Configurazione Avahi già presente"
    fi
else
    log "ATTENZIONE: Backup configurazione Avahi non trovato"
fi

# Verifica e ricrea utenti/gruppi se necessari
TM_USER="timemachine"
TM_GROUP="timemachine"
TM_PATH="/volume1/timemachine"
TM_PASSWORD="INSERISCI_LA_TUA_PASSWORD_QUI"

if ! getent group "$TM_GROUP" > /dev/null 2>&1; then
    log "Ricreazione gruppo $TM_GROUP..."
    groupadd "$TM_GROUP"
fi

if ! id "$TM_USER" &>/dev/null; then
    log "Ricreazione utente $TM_USER..."
    useradd -M -g "$TM_GROUP" "$TM_USER"
fi

# Verifica e ricrea password Samba se necessaria
if ! pdbedit -L | grep -q "^$TM_USER:"; then
    log "Ricreazione password Samba per $TM_USER..."
    (echo "$TM_PASSWORD"; echo "$TM_PASSWORD") | smbpasswd -a "$TM_USER" -s
    log "Password Samba ricreata"
else
    log "Password Samba già presente per $TM_USER"
fi

# Verifica directory Time Machine
if [ ! -d "$TM_PATH" ]; then
    log "Ricreazione directory Time Machine..."
    mkdir -p "$TM_PATH"
fi

# Imposta permessi corretti
chown -R "$TM_USER:$TM_GROUP" "$TM_PATH"
chmod -R 770 "$TM_PATH"

# Riavvia servizi
log "Riavvio servizi Samba e Avahi..."
systemctl restart smbd nmbd 2>/dev/null || service smbd restart
systemctl restart avahi-daemon 2>/dev/null || service avahi-daemon restart

# Abilita servizi
systemctl enable smbd nmbd avahi-daemon 2>/dev/null || true

# Salva database aggiornato per futuri riavvii
cp /var/lib/samba/private/passdb.tdb /data/samba-backup/ 2>/dev/null || true
cp /var/lib/samba/private/secrets.tdb /data/samba-backup/ 2>/dev/null || true

# Verifica stato servizi
if systemctl is-active --quiet smbd; then
    log "Servizio Samba attivo"
else
    log "ERRORE: Servizio Samba non attivo"
fi

if systemctl is-active --quiet avahi-daemon; then
    log "Servizio Avahi attivo"
else
    log "ERRORE: Servizio Avahi non attivo"
fi

log "=== Script on-boot completato ==="
