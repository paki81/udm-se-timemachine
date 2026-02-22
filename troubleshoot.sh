#!/bin/bash
#
# Script di troubleshooting per Time Machine su UDM SE
# Raccoglie informazioni diagnostiche e suggerisce soluzioni
#

GREEN='\033[0;32m'
RED='\033[0;31m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

echo "=========================================="
echo "  Troubleshooting Time Machine UDM SE"
echo "=========================================="
echo ""

# Funzione per eseguire comandi e mostrare output
run_check() {
    local title="$1"
    local command="$2"
    
    echo -e "${BLUE}▶${NC} $title"
    echo "---"
    eval "$command"
    echo ""
}

# 1. Informazioni sistema
run_check "Informazioni Sistema" "uname -a; uptime"

# 2. Spazio disco
run_check "Spazio Disco" "df -h | grep -E '(Filesystem|/mnt/data)'"

# 3. Stato servizi
run_check "Stato Servizi Samba" "systemctl status smbd nmbd --no-pager -l | head -20"
run_check "Stato Servizio Avahi" "systemctl status avahi-daemon --no-pager -l | head -20"

# 4. Processi attivi
run_check "Processi Samba" "ps aux | grep -E '(smbd|nmbd)' | grep -v grep"

# 5. Porte in ascolto
run_check "Porte di Rete" "netstat -tlnp | grep -E '(445|139|5353)'"

# 6. Configurazione Samba
if [ -f "/etc/samba/smb.conf" ]; then
    run_check "Configurazione Samba - Sezione Global" "grep -A 30 '\[global\]' /etc/samba/smb.conf | head -35"
    run_check "Configurazione Samba - Sezione TimeMachine" "grep -A 30 '\[TimeMachine\]' /etc/samba/smb.conf"
    run_check "Test Configurazione Samba" "testparm -s 2>&1 | head -50"
else
    echo -e "${RED}✗${NC} File smb.conf non trovato!"
    echo ""
fi

# 7. Utenti Samba
run_check "Utenti Samba" "pdbedit -L -v 2>&1 | head -30"

# 8. Configurazione Avahi
if [ -f "/etc/avahi/services/samba-timemachine.service" ]; then
    run_check "Configurazione Avahi" "cat /etc/avahi/services/samba-timemachine.service"
else
    echo -e "${RED}✗${NC} File configurazione Avahi non trovato!"
    echo ""
fi

# 9. Servizi Avahi attivi
run_check "Servizi Avahi Pubblicati" "avahi-browse -a -t 2>&1 | grep -E '(smb|adisk|device-info)' | head -20"

# 10. Permessi directory
if [ -d "/mnt/data/timemachine" ]; then
    run_check "Permessi Directory Time Machine" "ls -la /mnt/data/timemachine"
    run_check "Contenuto Directory Time Machine" "du -sh /mnt/data/timemachine/* 2>/dev/null | head -10"
else
    echo -e "${RED}✗${NC} Directory /mnt/data/timemachine non trovata!"
    echo ""
fi

# 11. Log Samba recenti
if [ -f "/var/log/samba/log.smbd" ]; then
    run_check "Log Samba Recenti (ultimi 30 righe)" "tail -30 /var/log/samba/log.smbd"
else
    echo "Nessun log Samba trovato"
    echo ""
fi

# 12. Connessioni attive
run_check "Connessioni SMB Attive" "smbstatus -b 2>&1"

# 13. Script on-boot
if [ -f "/mnt/data/on_boot.d/20-samba-timemachine.sh" ]; then
    run_check "Script on-boot presente" "ls -la /mnt/data/on_boot.d/20-samba-timemachine.sh"
    if [ -f "/mnt/data/samba-backup/on-boot.log" ]; then
        run_check "Log on-boot (ultime 20 righe)" "tail -20 /mnt/data/samba-backup/on-boot.log"
    fi
else
    echo -e "${YELLOW}⚠${NC} Script on-boot non installato (configurazione non persistente)"
    echo ""
fi

# 14. Test connettività locale
run_check "Test Connettività Locale SMB" "timeout 2 bash -c 'echo > /dev/tcp/localhost/445' && echo 'OK' || echo 'FAILED'"

# 15. Interfacce di rete
run_check "Interfacce di Rete" "ip addr show | grep -E '(inet |UP)'"

# Suggerimenti
echo "=========================================="
echo "  Suggerimenti"
echo "=========================================="
echo ""

# Controlla problemi comuni
ISSUES=0

if ! systemctl is-active --quiet smbd; then
    echo -e "${RED}✗${NC} Samba non attivo"
    echo "  Soluzione: systemctl restart smbd nmbd"
    ISSUES=$((ISSUES+1))
fi

if ! systemctl is-active --quiet avahi-daemon; then
    echo -e "${RED}✗${NC} Avahi non attivo"
    echo "  Soluzione: systemctl restart avahi-daemon"
    ISSUES=$((ISSUES+1))
fi

if ! grep -q "fruit:aapl = yes" /etc/samba/smb.conf 2>/dev/null; then
    echo -e "${RED}✗${NC} Configurazione macOS mancante in smb.conf"
    echo "  Soluzione: Riesegui ./setup-samba-timemachine.sh"
    ISSUES=$((ISSUES+1))
fi

if ! grep -q "\[TimeMachine\]" /etc/samba/smb.conf 2>/dev/null; then
    echo -e "${RED}✗${NC} Share TimeMachine non configurato"
    echo "  Soluzione: Riesegui ./setup-samba-timemachine.sh"
    ISSUES=$((ISSUES+1))
fi

if [ ! -f "/etc/avahi/services/samba-timemachine.service" ]; then
    echo -e "${RED}✗${NC} Configurazione Avahi mancante"
    echo "  Soluzione: Riesegui ./setup-samba-timemachine.sh"
    ISSUES=$((ISSUES+1))
fi

if [ ! -d "/mnt/data/timemachine" ]; then
    echo -e "${RED}✗${NC} Directory Time Machine mancante"
    echo "  Soluzione: mkdir -p /mnt/data/timemachine && chown timemachine:timemachine /mnt/data/timemachine"
    ISSUES=$((ISSUES+1))
fi

if ! netstat -tln 2>/dev/null | grep -q ":445 "; then
    echo -e "${RED}✗${NC} Porta 445 non in ascolto"
    echo "  Soluzione: systemctl restart smbd"
    ISSUES=$((ISSUES+1))
fi

if [ $ISSUES -eq 0 ]; then
    echo -e "${GREEN}✓${NC} Nessun problema evidente rilevato"
    echo ""
    echo "Se Time Machine non funziona ancora:"
    echo "  1. Verifica firewall sul Mac"
    echo "  2. Prova connessione manuale: smb://$(hostname -I | awk '{print $1}')/TimeMachine"
    echo "  3. Controlla log su Mac: log show --predicate 'subsystem == \"com.apple.TimeMachine\"' --last 10m"
fi

echo ""
echo "=========================================="
echo "Per salvare questo output:"
echo "  ./troubleshoot.sh > troubleshoot-output.txt"
echo "=========================================="
