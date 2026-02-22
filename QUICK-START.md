# 🚀 Quick Start - Time Machine on UDM SE

Quick setup to use your UDM SE with a 2TB drive as a Time Machine destination.

## ⚡ 5-Minute Setup

### 1️⃣ Enable SSH on UDM SE

1. Go to **https://192.168.1.1** (or your UDM SE IP)
2. **Settings** → **System** → **Console Settings**
3. Enable **SSH** and set a password

### 2️⃣ Connect via SSH

```bash
ssh root@192.168.1.1
# Enter the password you just set
```

### 3️⃣ Download and prepare scripts

```bash
# Create directory
mkdir -p /root/udm-timemachine
cd /root/udm-timemachine

# If you have the files locally, upload them via SCP:
# scp -r * root@192.168.1.1:/root/udm-timemachine/
```

### 4️⃣ Run the installation

```bash
# Make scripts executable
chmod +x *.sh
chmod +x on-boot-script/*.sh

# Install
./setup-samba-timemachine.sh
```

**During installation you will be asked:**
- Username (press ENTER to use `timemachine`)
- Maximum size (press ENTER to use 1800GB)
- Password for the user (choose a secure one!)
- Confirm password

### 5️⃣ Make it persistent (Important!)

```bash
./install-persistent.sh
```

### 6️⃣ Verify

```bash
./verify-setup.sh
```

You should see all green ✓ marks.

## 🍎 Connect your Mac

### Automatic Method (Easiest)

1. Open **System Settings** → **Time Machine**
2. Click **"Add Backup Disk"**
3. You will see **"TimeMachine"** in the list
4. Select it
5. Enter:
   - **Name**: `timemachine`
   - **Password**: the one you chose earlier
6. Done! ✅

### Manual Method

1. Open **Finder**
2. Press **⌘K** (Cmd+K)
3. Type: `smb://192.168.1.1/TimeMachine`
4. Enter credentials
5. Go to Time Machine and select the disk

## ❓ Common Issues

### "Server not found"

```bash
# On UDM SE
systemctl restart avahi-daemon
systemctl restart smbd
```

### "Insufficient privileges"

```bash
# On UDM SE
chown -R timemachine:timemachine /volume1/timemachine
chmod -R 770 /volume1/timemachine
```

### "Not working after update"

```bash
# On UDM SE
bash /data/on_boot.d/20-samba-timemachine.sh
```

## 📊 Useful Commands

```bash
# Verify status
./verify-setup.sh

# Check used space
df -h /volume1/timemachine

# Check logs
tail -f /var/log/samba/log.smbd

# Restart services
systemctl restart smbd avahi-daemon
```

## 🆘 Need Help?

Read the full guide: `README.md`

Or run:
```bash
./verify-setup.sh
```
