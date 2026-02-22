# 🍎 UDM SE Time Machine Backup Server

Turn your **UniFi Dream Machine SE** (with an installed HDD) into a fully functional, highly optimized, and persistent macOS Time Machine backup destination.

## ✨ Features

- **Optimized for macOS:** Uses Samba with `vfs_fruit` for native Time Machine compatibility.
- **High Performance & Stability:** SMB3 protocol with tuned TCP buffer and socket options to prevent disconnections during large, multi-gigabyte backups.
- **Zero-Config Discovery:** Avahi daemon integration makes the UDM SE appear automatically as a native "Time Capsule" in your Mac's Time Machine preferences.
- **100% Persistent:** Survives UniFi OS firmware updates and reboots via the `on_boot.d` framework. It automatically backs up and restores the Samba configuration and user password database.
- **Automated Setup:** Easy-to-use installation, verification, and troubleshooting scripts.

## 📋 Requirements

- **UniFi Dream Machine SE** (UDM SE) running UniFi OS 3.x or newer.
- An internal HDD installed and formatted (typically mounted at `/volume1`).
- SSH access enabled on the UDM SE.
- macOS 10.15 (Catalina) or newer on the client Macs.

## 🚀 Quick Start

If you're in a hurry, check out the [Quick Start Guide](QUICK-START.md) for a 5-minute setup.

## 🛠️ Installation

### 1. Enable SSH
Enable SSH in your UDM SE settings: **Settings** → **System** → **Console Settings** → Enable **SSH** and set a password.

### 2. Connect to UDM SE
Open your terminal and connect:
```bash
ssh root@192.168.1.1
```

### 3. Clone / Copy the Repository
Copy the scripts to the `/root` directory of your UDM SE.
```bash
mkdir -p /root/udm-timemachine
cd /root/udm-timemachine
# Upload the files using SCP from your Mac, or clone via Git
```
Make the scripts executable:
```bash
chmod +x *.sh
chmod +x on-boot-script/*.sh
```

### 4. Run the Setup Script
```bash
./setup-samba-timemachine.sh
```
This script will install Samba and Avahi, configure the SMB share, apply macOS-specific optimizations, and create the dedicated `timemachine` user.

### 5. Make it Persistent (Crucial Step)
To ensure your configuration and passwords survive UDM SE firmware updates:
```bash
./install-persistent.sh
```
This installs the `on_boot.d` framework and sets up the auto-restore script.

## 🍎 Connecting from your Mac

1. Open **System Settings** (or System Preferences) on your Mac.
2. Go to **Time Machine** and click **Add Backup Disk**.
3. You should see **TimeMachine - UDM-SE.local** in the list of available disks.
4. Select it and click **Set Up Disk**.
5. When prompted, enter the username (`timemachine`) and the password you set during the installation.
6. The backup will begin automatically!

*Note: The initial backup over Wi-Fi may take several hours. Subsequent incremental backups will be much faster. If possible, use an Ethernet connection for the first backup.*

## 🔍 Verification and Troubleshooting

### Check System Status
You can verify if all services are running and correctly configured by running:
```bash
./verify-setup.sh
```

### Disconnections During Backup
If you experience the error *"The network backup disk was disconnected"*, the system is already configured with TCP optimizations to prevent this. Ensure that your Mac does not go to sleep during the backup (**System Settings** → **Battery** → **Prevent automatic sleeping on power adapter**).

### Logs
- **Samba Logs:** `tail -f /var/log/samba/log.smbd`
- **Boot Script Logs:** `cat /data/samba-backup/on-boot.log`

## 🧹 Uninstallation

If you wish to remove the Time Machine configuration entirely:
```bash
./uninstall.sh
```
You will be prompted to choose whether to keep or delete the existing backup data.

## 📜 License

This project is provided "as is" without warranties. Use at your own risk. 
Inspired by the amazing work of the [unifios-utilities](https://github.com/unifi-utilities/unifios-utilities) community.
