#!/bin/bash
#
# Script per installare on_boot.d e rendere persistente la configurazione Samba
# su UDM SE attraverso gli aggiornamenti firmware
#

set -e

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

log_info() {
    echo -e "${GREEN}[INFO]${NC} $1"
}

log_warn() {
    echo -e "${YELLOW}[WARN]${NC} $1"
}

log_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

if [ "$EUID" -ne 0 ]; then 
    log_error "Questo script deve essere eseguito come root"
    exit 1
fi

log_info "=== Installazione sistema di persistenza per Samba Time Machine ==="

# 1. Installa on_boot.d se non presente
if [ ! -d "/mnt/data/on_boot.d" ]; then
    log_info "Installazione on_boot.d..."
    curl -fsL "https://raw.githubusercontent.com/unifi-utilities/unifios-utilities/main/on-boot-script/remote_install.sh" | /bin/sh
    log_info "on_boot.d installato con successo"
else
    log_info "on_boot.d già installato"
fi

# 2. Copia script on-boot
log_info "Installazione script on-boot per Samba..."
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ON_BOOT_SCRIPT="/data/on_boot.d/20-samba-timemachine.sh"

if [ -f "$SCRIPT_DIR/on-boot-script/20-samba-timemachine.sh" ]; then
    cp "$SCRIPT_DIR/on-boot-script/20-samba-timemachine.sh" "$ON_BOOT_SCRIPT"
    chmod +x "$ON_BOOT_SCRIPT"
    log_info "Script on-boot installato in $ON_BOOT_SCRIPT"
else
    log_error "Script on-boot non trovato in $SCRIPT_DIR/on-boot-script/"
    exit 1
fi

# 3. Crea backup delle configurazioni
log_info "Creazione backup configurazioni..."
mkdir -p /data/samba-backup

if [ -f "/etc/samba/smb.conf" ]; then
    cp /etc/samba/smb.conf /data/samba-backup/smb.conf
    log_info "Backup smb.conf creato"
else
    log_warn "File smb.conf non trovato - eseguire prima setup-samba-timemachine.sh"
fi

if [ -f "/etc/avahi/services/samba-timemachine.service" ]; then
    cp /etc/avahi/services/samba-timemachine.service /data/samba-backup/samba-timemachine.service
    log_info "Backup configurazione Avahi creato"
else
    log_warn "File configurazione Avahi non trovato"
fi

# 4. Test dello script on-boot
log_info "Test esecuzione script on-boot..."
if bash "$ON_BOOT_SCRIPT"; then
    log_info "Script on-boot testato con successo"
else
    log_error "Errore durante test script on-boot"
    exit 1
fi

echo ""
echo "=========================================="
log_info "Installazione completata!"
echo "=========================================="
echo ""
echo "La configurazione Samba Time Machine è ora persistente."
echo "Sopravviverà agli aggiornamenti firmware del UDM SE."
echo ""
echo "File installati:"
echo "  - Script on-boot: $ON_BOOT_SCRIPT"
echo "  - Backup Samba: /data/samba-backup/smb.conf"
echo "  - Backup Avahi: /data/samba-backup/samba-timemachine.service"
echo "  - Log on-boot: /data/samba-backup/on-boot.log"
echo ""
echo "Lo script on-boot verrà eseguito automaticamente ad ogni riavvio."
echo "=========================================="
