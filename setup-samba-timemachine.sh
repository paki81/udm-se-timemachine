#!/bin/bash
#
# UDM SE - Configurazione Samba per Time Machine
# Script per configurare una condivisione SMB ottimizzata per Time Machine su UniFi Dream Machine SE
# Versione: 1.0 - 2024
#

set -e

# Colori per output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Funzione per log
log_info() {
    echo -e "${GREEN}[INFO]${NC} $1"
}

log_warn() {
    echo -e "${YELLOW}[WARN]${NC} $1"
}

log_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

# Verifica che lo script sia eseguito come root
if [ "$EUID" -ne 0 ]; then 
    log_error "Questo script deve essere eseguito come root"
    exit 1
fi

log_info "=== Configurazione Samba per Time Machine su UDM SE ==="

# Configurazione variabili
SAMBA_CONF="/etc/samba/smb.conf"
SAMBA_CONF_BACKUP="/etc/samba/smb.conf.backup.$(date +%Y%m%d_%H%M%S)"
TM_SHARE_NAME="TimeMachine"
TM_PATH="/mnt/data/timemachine"
TM_USER="timemachine"
TM_GROUP="timemachine"
TM_MAX_SIZE="1800G"  # Lascia spazio per altri dati (1.8TB su 2TB)

# Richiedi password per utente Time Machine
echo ""
read -p "Inserisci username per Time Machine (default: timemachine): " INPUT_USER
if [ ! -z "$INPUT_USER" ]; then
    TM_USER="$INPUT_USER"
fi

echo ""
read -p "Inserisci dimensione massima backup Time Machine in GB (default: 1800G): " INPUT_SIZE
if [ ! -z "$INPUT_SIZE" ]; then
    TM_MAX_SIZE="${INPUT_SIZE}G"
fi

# 1. Installa Samba e Avahi se non presenti
log_info "Verifica installazione Samba e Avahi..."
if ! command -v smbd &> /dev/null; then
    log_info "Installazione Samba..."
    apt-get update
    apt-get install -y samba samba-common-bin
else
    log_info "Samba già installato"
fi

if ! command -v avahi-daemon &> /dev/null; then
    log_info "Installazione Avahi..."
    apt-get install -y avahi-daemon avahi-utils
else
    log_info "Avahi già installato"
fi

# 2. Crea gruppo e utente per Time Machine
log_info "Creazione gruppo e utente Time Machine..."
if ! getent group "$TM_GROUP" > /dev/null 2>&1; then
    groupadd "$TM_GROUP"
    log_info "Gruppo $TM_GROUP creato"
else
    log_info "Gruppo $TM_GROUP già esistente"
fi

if ! id "$TM_USER" &>/dev/null; then
    useradd -M -g "$TM_GROUP" "$TM_USER"
    log_info "Utente $TM_USER creato"
else
    log_info "Utente $TM_USER già esistente"
fi

# Imposta password Samba per l'utente
log_info "Configurazione password Samba per utente $TM_USER..."
echo ""
smbpasswd -a "$TM_USER"

# 3. Crea directory per Time Machine
log_info "Creazione directory Time Machine: $TM_PATH"
mkdir -p "$TM_PATH"
chown -R "$TM_USER:$TM_GROUP" "$TM_PATH"
chmod -R 770 "$TM_PATH"

# 4. Backup configurazione Samba esistente
if [ -f "$SAMBA_CONF" ]; then
    log_info "Backup configurazione Samba esistente in $SAMBA_CONF_BACKUP"
    cp "$SAMBA_CONF" "$SAMBA_CONF_BACKUP"
fi

# 5. Configura Samba
log_info "Configurazione Samba per Time Machine..."

# Verifica se la configurazione Time Machine esiste già
if grep -q "\[$TM_SHARE_NAME\]" "$SAMBA_CONF" 2>/dev/null; then
    log_warn "Configurazione Time Machine già presente in smb.conf"
    read -p "Vuoi sovrascriverla? (s/n): " OVERWRITE
    if [ "$OVERWRITE" != "s" ] && [ "$OVERWRITE" != "S" ]; then
        log_info "Configurazione esistente mantenuta"
        exit 0
    fi
    # Rimuovi la sezione esistente
    sed -i "/\[$TM_SHARE_NAME\]/,/^$/d" "$SAMBA_CONF"
fi

# Aggiungi configurazione globale per macOS se non presente
if ! grep -q "fruit:aapl = yes" "$SAMBA_CONF" 2>/dev/null; then
    log_info "Aggiunta configurazione globale per compatibilità macOS..."
    
    # Trova la sezione [global] e aggiungi le configurazioni
    sed -i '/\[global\]/a\
\
# === Configurazione per compatibilità macOS e Time Machine ===\
# Abilita estensioni Apple\
fruit:aapl = yes\
fruit:nfs_aces = no\
fruit:copyfile = no\
fruit:model = MacSamba\
\
# Eredita permessi dalla directory padre\
inherit permissions = yes\
\
# Disabilita registrazione mDNS di Samba (usa Avahi)\
multicast dns register = no\
\
# Versioni protocollo SMB\
client max protocol = SMB3\
client min protocol = SMB2_02\
server max protocol = SMB3\
server min protocol = SMB2_02\
\
# Supporto extended attributes per macOS\
ea support = yes' "$SAMBA_CONF"
fi

# Aggiungi configurazione share Time Machine
log_info "Aggiunta configurazione share Time Machine..."
cat >> "$SAMBA_CONF" << EOF

# === Time Machine Share ===
[$TM_SHARE_NAME]
comment = Time Machine Backup per macOS
path = $TM_PATH
valid users = $TM_USER
browseable = yes
writable = yes
guest ok = no
read only = no
available = yes

# Moduli VFS (ordine critico!)
vfs objects = catia fruit streams_xattr

# Configurazione Time Machine
fruit:time machine = yes
fruit:time machine max size = $TM_MAX_SIZE

# Ottimizzazioni per Time Machine
durable handles = yes
kernel oplocks = no
kernel share modes = no
posix locking = no
fruit:posix_rename = yes
fruit:metadata = stream
fruit:wipe_intentionally_left_blank_rfork = yes
fruit:delete_empty_adfiles = yes

# Permessi
inherit acls = yes
inherit permissions = yes

EOF

log_info "Configurazione Samba completata"

# 6. Configura Avahi per discovery Time Machine
log_info "Configurazione Avahi per discovery Time Machine..."
AVAHI_SERVICE="/etc/avahi/services/samba-timemachine.service"

cat > "$AVAHI_SERVICE" << 'EOF'
<?xml version="1.0" standalone='no'?>
<!DOCTYPE service-group SYSTEM "avahi-service.dtd">
<service-group>
    <name replace-wildcards="yes">%h</name>
    
    <!-- Servizio SMB -->
    <service>
        <type>_smb._tcp</type>
        <port>445</port>
    </service>
    
    <!-- Identificazione come Time Capsule per macOS -->
    <service>
        <type>_device-info._tcp</type>
        <port>0</port>
        <txt-record>model=TimeCapsule8,119</txt-record>
    </service>
    
    <!-- Annuncio Time Machine -->
    <service>
        <type>_adisk._tcp</type>
        <txt-record>dk0=adVN=TimeMachine,adVF=0x82</txt-record>
        <txt-record>sys=waMa=0,adVF=0x100</txt-record>
    </service>
</service-group>
EOF

log_info "Configurazione Avahi completata"

# 7. Riavvia servizi
log_info "Riavvio servizi Samba e Avahi..."
systemctl restart smbd nmbd 2>/dev/null || service smbd restart
systemctl restart avahi-daemon 2>/dev/null || service avahi-daemon restart

# Abilita servizi all'avvio
systemctl enable smbd nmbd avahi-daemon 2>/dev/null || true

# 8. Verifica configurazione
log_info "Verifica configurazione..."
if testparm -s "$SAMBA_CONF" > /dev/null 2>&1; then
    log_info "Configurazione Samba valida"
else
    log_error "Errore nella configurazione Samba"
    log_error "Ripristino backup..."
    cp "$SAMBA_CONF_BACKUP" "$SAMBA_CONF"
    systemctl restart smbd nmbd
    exit 1
fi

# 9. Mostra informazioni finali
echo ""
echo "=========================================="
log_info "Configurazione completata con successo!"
echo "=========================================="
echo ""
echo "Informazioni per connessione Time Machine:"
echo "  - Nome share: $TM_SHARE_NAME"
echo "  - Utente: $TM_USER"
echo "  - Path: $TM_PATH"
echo "  - Dimensione massima: $TM_MAX_SIZE"
echo ""
echo "Sul tuo Mac:"
echo "  1. Apri Preferenze di Sistema > Time Machine"
echo "  2. Clicca su 'Seleziona disco di backup'"
echo "  3. Il server dovrebbe apparire automaticamente come '$TM_SHARE_NAME'"
echo "  4. Selezionalo e inserisci le credenziali:"
echo "     - Nome utente: $TM_USER"
echo "     - Password: (quella impostata durante lo script)"
echo ""
echo "In alternativa, da Finder:"
echo "  - Premi Cmd+K"
echo "  - Inserisci: smb://$(hostname -I | awk '{print $1}')/$TM_SHARE_NAME"
echo ""
log_info "Log backup configurazione: $SAMBA_CONF_BACKUP"
echo "=========================================="
