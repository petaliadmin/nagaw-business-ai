#!/bin/bash
set -euo pipefail

# EC2 Ubuntu 22.04 bootstrap script for Nagaw Business AI
# Run as root: sudo bash bootstrap.sh

DEPLOY_USER="nagaw"
APP_DIR="/opt/nagaw"

log() { echo "[$(date '+%Y-%m-%d %H:%M:%S')] $*"; }

# System updates
log "Updating system..."
apt-get update -qq
DEBIAN_FRONTEND=noninteractive apt-get upgrade -y -qq

# Essential packages
log "Installing dependencies..."
apt-get install -y -qq \
    curl wget git unzip \
    ufw fail2ban \
    logrotate \
    ca-certificates gnupg lsb-release

# Docker
log "Installing Docker..."
install -m 0755 -d /etc/apt/keyrings
curl -fsSL https://download.docker.com/linux/ubuntu/gpg | gpg --dearmor -o /etc/apt/keyrings/docker.gpg
chmod a+r /etc/apt/keyrings/docker.gpg
echo "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/docker.gpg] \
    https://download.docker.com/linux/ubuntu $(lsb_release -cs) stable" \
    > /etc/apt/sources.list.d/docker.list
apt-get update -qq
apt-get install -y -qq docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin

systemctl enable docker
systemctl start docker

# Deploy user
log "Creating deploy user..."
useradd -m -s /bin/bash "$DEPLOY_USER" || true
usermod -aG docker "$DEPLOY_USER"
mkdir -p "/home/$DEPLOY_USER/.ssh"
chmod 700 "/home/$DEPLOY_USER/.ssh"

# App directory
log "Setting up app directory..."
mkdir -p "$APP_DIR"
chown "$DEPLOY_USER:$DEPLOY_USER" "$APP_DIR"

# Firewall
log "Configuring UFW..."
ufw --force reset
ufw default deny incoming
ufw default allow outgoing
ufw allow ssh
ufw allow 80/tcp
ufw allow 443/tcp
ufw --force enable

# Fail2ban
log "Configuring fail2ban..."
cat > /etc/fail2ban/jail.local << 'EOF'
[DEFAULT]
bantime = 3600
findtime = 600
maxretry = 5
backend = systemd

[sshd]
enabled = true
port = ssh
logpath = %(sshd_log)s

[nginx-http-auth]
enabled = true

[nginx-botsearch]
enabled = true
EOF
systemctl enable fail2ban
systemctl restart fail2ban

# Logrotate for Docker
cat > /etc/logrotate.d/docker << 'EOF'
/var/lib/docker/containers/*/*.log {
    rotate 7
    daily
    compress
    missingok
    notifempty
    copytruncate
}
EOF

# Swap (1GB for t3.small/t3.medium)
if ! swapon --show | grep -q /swapfile; then
    log "Creating swap..."
    fallocate -l 2G /swapfile
    chmod 600 /swapfile
    mkswap /swapfile
    swapon /swapfile
    echo '/swapfile none swap sw 0 0' >> /etc/fstab
    echo 'vm.swappiness=10' >> /etc/sysctl.conf
    sysctl -p
fi

# System limits
cat >> /etc/security/limits.conf << 'EOF'
nagaw soft nofile 65535
nagaw hard nofile 65535
EOF

log "Bootstrap complete. Reboot recommended."
log "Next: run deploy.sh as the '$DEPLOY_USER' user."
