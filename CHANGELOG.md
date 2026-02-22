# Changelog

Tutte le modifiche importanti a questo progetto saranno documentate in questo file.

## [1.0.0] - 2024-11-02

### Aggiunto
- Script di setup iniziale (`setup-samba-timemachine.sh`)
- Sistema di persistenza con on_boot.d (`install-persistent.sh`)
- Script on-boot per mantenere configurazione dopo aggiornamenti firmware
- Script di verifica completo (`verify-setup.sh`)
- Script di troubleshooting (`troubleshoot.sh`)
- Script di disinstallazione (`uninstall.sh`)
- Documentazione completa in italiano (README.md)
- Guida rapida in italiano (QUICK-START-IT.md)

### Caratteristiche
- Configurazione Samba ottimizzata per Time Machine
- Supporto VFS fruit per compatibilità macOS
- Discovery automatico tramite Avahi/mDNS
- Protocollo SMB3 per prestazioni e sicurezza
- Limite dimensione backup configurabile
- Persistenza attraverso aggiornamenti firmware UDM SE
- Sistema di backup automatico configurazioni
- Logging completo per troubleshooting

### Compatibilità
- UniFi Dream Machine SE (UDM SE)
- UniFi OS 3.x e successivi
- macOS 10.15 (Catalina) e successivi
- Samba 4.x
- Avahi 0.7+

### Note
- Testato su UDM SE con firmware UniFi OS 3.2.7
- Testato con macOS Sonoma 14.x
- Backup iniziale può richiedere diverse ore
- Consigliato lasciare almeno 200GB liberi sul disco

## [Prossime Versioni]

### Pianificato per 1.1.0
- [ ] Supporto multi-utente
- [ ] Configurazione quote per utente
- [ ] Script di monitoraggio automatico spazio disco
- [ ] Notifiche quando spazio disco basso
- [ ] Supporto per più share Time Machine
- [ ] Interfaccia web per gestione (opzionale)

### In Considerazione
- [ ] Supporto UDM Pro (non solo SE)
- [ ] Backup automatico configurazione su cloud
- [ ] Integrazione con UniFi Protect
- [ ] Supporto NFS oltre a SMB
- [ ] Container Docker alternativo
