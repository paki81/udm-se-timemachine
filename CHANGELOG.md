# Changelog

All notable changes to this project will be documented in this file.

## [1.0.0] - 2024-11-02

### Added
- Initial setup script (`setup-samba-timemachine.sh`)
- Persistence system with on_boot.d (`install-persistent.sh`)
- On-boot script to maintain configuration after firmware updates
- Complete verification script (`verify-setup.sh`)
- Troubleshooting script (`troubleshoot.sh`)
- Uninstallation script (`uninstall.sh`)
- Complete documentation in English (README.md)
- Quick start guide (QUICK-START.md)

### Features
- Samba configuration optimized for Time Machine
- VFS fruit support for macOS compatibility
- Automatic discovery via Avahi/mDNS
- SMB3 protocol for performance and security
- Configurable backup size limit
- Persistence across UDM SE firmware updates
- Automatic configuration backup system
- Comprehensive logging for troubleshooting

### Compatibility
- UniFi Dream Machine SE (UDM SE)
- UniFi OS 3.x and later
- macOS 10.15 (Catalina) and later
- Samba 4.x
- Avahi 0.7+

### Notes
- Tested on UDM SE with firmware UniFi OS 3.2.7
- Tested with macOS Sonoma 14.x
- Initial backup may take several hours
- Recommended to leave at least 200GB free on the drive

## [Upcoming Versions]

### Planned for 1.1.0
- [ ] Multi-user support
- [ ] Per-user quota configuration
- [ ] Automatic disk space monitoring script
- [ ] Notifications when disk space is low
- [ ] Support for multiple Time Machine shares
- [ ] Web interface for management (optional)

### Under Consideration
- [ ] UDM Pro support (not just SE)
- [ ] Automatic configuration backup to cloud
- [ ] Integration with UniFi Protect
- [ ] NFS support in addition to SMB
- [ ] Alternative Docker container
