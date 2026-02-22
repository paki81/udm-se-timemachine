#!/bin/bash
#
# Script di verifica configurazione Samba Time Machine su UDM SE
#

GREEN='\033[0;32m'
RED='\033[0;31m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

check_ok() {
    echo -e "${GREEN}✓${NC} $1"
}

check_fail() {
    echo -e "${RED}✗${NC} $1"
}

check_warn() {
    echo -e "${YELLOW}⚠${NC} $1"
}

info() {
    echo -e "${BLUE}ℹ${NC} $1"
}

echo "=========================================="
echo "  Verifica Configurazione Time Machine"
echo "=========================================="
echo ""

# 1. Verifica Samba installato
echo "1. Verifica Samba..."
if command -v smbd &> /dev/null; then
    SAMBA_VERSION=$(smbd --version | awk '{print $2}')
    check_ok "Samba installato (versione $SAMBA_VERSION)"
else
    check_fail "Samba NON installato"
    exit 1
fi

# 2. Verifica Avahi installato
echo ""
echo "2. Verifica Avahi..."
if command -v avahi-daemon &> /dev/null; then
    check_ok "Avahi installato"
else
    check_fail "Avahi NON installato"
fi

# 3. Verifica servizi attivi
echo ""
echo "3. Verifica servizi attivi..."
if systemctl is-active --quiet smbd 2>/dev/null || service smbd status &>/dev/null; then
    check_ok "Servizio Samba attivo"
else
    check_fail "Servizio Samba NON attivo"
fi

if systemctl is-active --quiet nmbd 2>/dev/null || service nmbd status &>/dev/null; then
    check_ok "Servizio NetBIOS attivo"
else
    check_warn "Servizio NetBIOS NON attivo (opzionale)"
fi

if systemctl is-active --quiet avahi-daemon 2>/dev/null || service avahi-daemon status &>/dev/null; then
    check_ok "Servizio Avahi attivo"
else
    check_fail "Servizio Avahi NON attivo"
fi

# 4. Verifica configurazione Samba
echo ""
echo "4. Verifica configurazione Samba..."
if [ -f "/etc/samba/smb.conf" ]; then
    check_ok "File smb.conf presente"
    
    if grep -q "fruit:aapl = yes" /etc/samba/smb.conf; then
        check_ok "Configurazione macOS presente"
    else
        check_fail "Configurazione macOS mancante"
    fi
    
    if grep -q "\[TimeMachine\]" /etc/samba/smb.conf; then
        check_ok "Share Time Machine configurato"
        
        # Estrai informazioni share
        TM_PATH=$(grep -A 20 "\[TimeMachine\]" /etc/samba/smb.conf | grep "path = " | head -1 | awk '{print $3}')
        TM_USER=$(grep -A 20 "\[TimeMachine\]" /etc/samba/smb.conf | grep "valid users = " | head -1 | awk '{print $4}')
        
        info "  Path: $TM_PATH"
        info "  Utente: $TM_USER"
    else
        check_fail "Share Time Machine NON configurato"
    fi
    
    # Verifica sintassi
    if testparm -s /etc/samba/smb.conf > /dev/null 2>&1; then
        check_ok "Sintassi smb.conf valida"
    else
        check_fail "Errori nella sintassi smb.conf"
    fi
else
    check_fail "File smb.conf NON trovato"
fi

# 5. Verifica configurazione Avahi
echo ""
echo "5. Verifica configurazione Avahi..."
if [ -f "/etc/avahi/services/samba-timemachine.service" ]; then
    check_ok "Configurazione Avahi presente"
    
    if grep -q "_adisk._tcp" /etc/avahi/services/samba-timemachine.service; then
        check_ok "Annuncio Time Machine configurato"
    else
        check_warn "Annuncio Time Machine potrebbe essere incompleto"
    fi
else
    check_fail "Configurazione Avahi NON trovata"
fi

# 6. Verifica utente e gruppo
echo ""
echo "6. Verifica utente e gruppo..."
if [ ! -z "$TM_USER" ]; then
    if id "$TM_USER" &>/dev/null; then
        check_ok "Utente $TM_USER esiste"
        
        # Verifica password Samba
        if pdbedit -L | grep -q "$TM_USER"; then
            check_ok "Password Samba configurata per $TM_USER"
        else
            check_fail "Password Samba NON configurata per $TM_USER"
        fi
    else
        check_fail "Utente $TM_USER NON esiste"
    fi
fi

# 7. Verifica directory Time Machine
echo ""
echo "7. Verifica directory Time Machine..."
if [ ! -z "$TM_PATH" ] && [ -d "$TM_PATH" ]; then
    check_ok "Directory $TM_PATH esiste"
    
    # Verifica permessi
    OWNER=$(stat -c '%U:%G' "$TM_PATH")
    info "  Proprietario: $OWNER"
    
    PERMS=$(stat -c '%a' "$TM_PATH")
    info "  Permessi: $PERMS"
    
    if [ -w "$TM_PATH" ]; then
        check_ok "Directory scrivibile"
    else
        check_warn "Directory potrebbe non essere scrivibile"
    fi
else
    check_fail "Directory Time Machine NON trovata"
fi

# 8. Verifica porte aperte
echo ""
echo "8. Verifica porte di rete..."
if netstat -tln 2>/dev/null | grep -q ":445 "; then
    check_ok "Porta SMB 445 in ascolto"
else
    check_fail "Porta SMB 445 NON in ascolto"
fi

if netstat -uln 2>/dev/null | grep -q ":5353 "; then
    check_ok "Porta mDNS 5353 in ascolto"
else
    check_warn "Porta mDNS 5353 NON in ascolto (Avahi potrebbe non funzionare)"
fi

# 9. Verifica persistenza
echo ""
echo "9. Verifica configurazione persistente..."
if [ -f "/data/on_boot.d/20-samba-timemachine.sh" ]; then
    check_ok "Script on-boot installato"
    
    if [ -x "/data/on_boot.d/20-samba-timemachine.sh" ]; then
        check_ok "Script on-boot eseguibile"
    else
        check_fail "Script on-boot NON eseguibile"
    fi
else
    check_warn "Script on-boot NON installato (configurazione non persistente)"
fi

if [ -f "/data/samba-backup/smb.conf" ]; then
    check_ok "Backup configurazione presente"
else
    check_warn "Backup configurazione NON trovato"
fi

# 10. Test connettività
echo ""
echo "10. Test connettività locale..."
IP_ADDRESS=$(hostname -I | awk '{print $1}')
info "Indirizzo IP: $IP_ADDRESS"

if timeout 2 bash -c "echo > /dev/tcp/localhost/445" 2>/dev/null; then
    check_ok "Connessione locale alla porta 445 riuscita"
else
    check_fail "Impossibile connettersi alla porta 445"
fi

# Riepilogo
echo ""
echo "=========================================="
echo "  Riepilogo"
echo "=========================================="
echo ""
echo "Per connettere il Mac:"
echo "  1. Apri Preferenze di Sistema > Time Machine"
echo "  2. Seleziona 'Disco di backup'"
echo "  3. Cerca il server nella rete"
echo ""
echo "Oppure da Finder (Cmd+K):"
echo "  smb://$IP_ADDRESS/TimeMachine"
echo ""
echo "Credenziali:"
if [ ! -z "$TM_USER" ]; then
    echo "  Utente: $TM_USER"
    echo "  Password: (quella impostata durante il setup)"
fi
echo ""
echo "=========================================="
