#!/bin/bash
#
# Script per rimuovere completamente la configurazione Time Machine da UDM SE
# ATTENZIONE: Questo script rimuoverà TUTTI i backup Time Machine!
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

echo "=========================================="
echo "  Disinstallazione Time Machine UDM SE"
echo "=========================================="
echo ""
log_warn "ATTENZIONE: Questo script rimuoverà:"
echo "  - Configurazione Samba Time Machine"
echo "  - Configurazione Avahi"
echo "  - Script on-boot"
echo "  - Utente timemachine"
echo ""
log_error "OPZIONALE: Rimozione dati backup (IRREVERSIBILE!)"
echo ""

read -p "Vuoi continuare? (digita 'SI' per confermare): " CONFIRM
if [ "$CONFIRM" != "SI" ]; then
    log_info "Disinstallazione annullata"
    exit 0
fi

echo ""
read -p "Vuoi ELIMINARE anche i dati di backup? (digita 'ELIMINA' per confermare): " DELETE_DATA

# 1. Ferma servizi
log_info "Arresto servizi..."
systemctl stop smbd nmbd 2>/dev/null || service smbd stop 2>/dev/null || true

# 2. Backup configurazione prima di rimuovere
BACKUP_DIR="/mnt/data/samba-backup/uninstall-backup-$(date +%Y%m%d_%H%M%S)"
log_info "Creazione backup in $BACKUP_DIR..."
mkdir -p "$BACKUP_DIR"

if [ -f "/etc/samba/smb.conf" ]; then
    cp /etc/samba/smb.conf "$BACKUP_DIR/" 2>/dev/null || true
fi

if [ -f "/etc/avahi/services/samba-timemachine.service" ]; then
    cp /etc/avahi/services/samba-timemachine.service "$BACKUP_DIR/" 2>/dev/null || true
fi

# 3. Rimuovi configurazione Samba Time Machine
log_info "Rimozione configurazione Samba..."
if [ -f "/etc/samba/smb.conf" ]; then
    # Rimuovi sezione Time Machine
    sed -i '/# === Time Machine Share ===/,/^$/d' /etc/samba/smb.conf
    
    # Rimuovi configurazione globale macOS se presente
    sed -i '/# === Configurazione per compatibilità macOS/,/^ea support = yes/d' /etc/samba/smb.conf
    
    log_info "Configurazione Samba pulita"
fi

# 4. Rimuovi configurazione Avahi
log_info "Rimozione configurazione Avahi..."
if [ -f "/etc/avahi/services/samba-timemachine.service" ]; then
    rm -f /etc/avahi/services/samba-timemachine.service
    log_info "Configurazione Avahi rimossa"
fi

# 5. Rimuovi script on-boot
log_info "Rimozione script on-boot..."
if [ -f "/mnt/data/on_boot.d/20-samba-timemachine.sh" ]; then
    rm -f /mnt/data/on_boot.d/20-samba-timemachine.sh
    log_info "Script on-boot rimosso"
fi

# 6. Rimuovi utente Samba
log_info "Rimozione utente Samba..."
if pdbedit -L | grep -q "timemachine"; then
    smbpasswd -x timemachine 2>/dev/null || true
    log_info "Utente Samba rimosso"
fi

# 7. Rimuovi utente e gruppo sistema
log_info "Rimozione utente e gruppo sistema..."
if id "timemachine" &>/dev/null; then
    userdel timemachine 2>/dev/null || true
    log_info "Utente sistema rimosso"
fi

if getent group "timemachine" > /dev/null 2>&1; then
    groupdel timemachine 2>/dev/null || true
    log_info "Gruppo sistema rimosso"
fi

# 8. Rimuovi dati se richiesto
if [ "$DELETE_DATA" = "ELIMINA" ]; then
    log_warn "Rimozione dati backup Time Machine..."
    if [ -d "/mnt/data/timemachine" ]; then
        # Crea backup compresso prima di eliminare
        log_info "Creazione backup compresso dei dati (può richiedere tempo)..."
        tar -czf "$BACKUP_DIR/timemachine-data-backup.tar.gz" -C /mnt/data timemachine 2>/dev/null || true
        
        rm -rf /mnt/data/timemachine
        log_warn "Dati backup eliminati!"
        log_info "Backup salvato in: $BACKUP_DIR/timemachine-data-backup.tar.gz"
    fi
else
    log_info "Dati backup mantenuti in /mnt/data/timemachine"
fi

# 9. Pulisci backup configurazioni
log_info "Pulizia backup configurazioni..."
rm -rf /mnt/data/samba-backup/smb.conf 2>/dev/null || true
rm -rf /mnt/data/samba-backup/samba-timemachine.service 2>/dev/null || true
rm -rf /mnt/data/samba-backup/on-boot.log 2>/dev/null || true

# 10. Riavvia servizi
log_info "Riavvio servizi..."
systemctl restart smbd nmbd 2>/dev/null || service smbd restart 2>/dev/null || true
systemctl restart avahi-daemon 2>/dev/null || service avahi-daemon restart 2>/dev/null || true

# Riepilogo
echo ""
echo "=========================================="
log_info "Disinstallazione completata!"
echo "=========================================="
echo ""
echo "Elementi rimossi:"
echo "  ✓ Configurazione Samba Time Machine"
echo "  ✓ Configurazione Avahi"
echo "  ✓ Script on-boot"
echo "  ✓ Utente timemachine"
if [ "$DELETE_DATA" = "ELIMINA" ]; then
    echo "  ✓ Dati backup Time Machine"
else
    echo "  - Dati backup mantenuti in /mnt/data/timemachine"
fi
echo ""
echo "Backup configurazione salvato in:"
echo "  $BACKUP_DIR"
echo ""
if [ "$DELETE_DATA" = "ELIMINA" ]; then
    echo "Backup dati salvato in:"
    echo "  $BACKUP_DIR/timemachine-data-backup.tar.gz"
    echo ""
fi
echo "Per reinstallare, esegui nuovamente:"
echo "  ./setup-samba-timemachine.sh"
echo "=========================================="
