#!/bin/bash
#
# Script per monitorare connessioni Time Machine
#

echo "=== Monitoraggio Connessioni Time Machine ==="
echo "Premi CTRL+C per fermare"
echo ""

while true; do
    TIMESTAMP=$(date '+%Y-%m-%d %H:%M:%S')
    
    # Conta connessioni attive
    CONNECTIONS=$(smbstatus -b 2>/dev/null | grep -c timemachine)
    
    # IP client connesso
    CLIENT_IP=$(smbstatus -b 2>/dev/null | grep timemachine | awk '{print $4}' | head -1)
    
    # Verifica porta 445
    PORT_445=$(netstat -an | grep -c ":445.*ESTABLISHED")
    
    # Spazio disco
    DISK_USAGE=$(df -h /volume1 | tail -1 | awk '{print $5}')
    
    # Output
    echo "[$TIMESTAMP] Connessioni: $CONNECTIONS | Client: $CLIENT_IP | Port 445: $PORT_445 | Disco: $DISK_USAGE"
    
    # Log su file
    echo "[$TIMESTAMP] Connessioni: $CONNECTIONS | Client: $CLIENT_IP | Port 445: $PORT_445 | Disco: $DISK_USAGE" >> /data/samba-backup/connection-monitor.log
    
    sleep 10
done
