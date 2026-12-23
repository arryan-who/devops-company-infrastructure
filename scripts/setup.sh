#!/bin/bash

# DevOps Company Infrastructure - Setup Script
# Target: Ubuntu 24.04+

set -Eeuo pipefail

APP_NAME="devops-company-infrastructure"
SERVICE_NAME="devops-app"
SERVICE_USER="devopsapp"

DEPLOY_DIR="/opt/$APP_NAME"
STATE_DIR="/var/lib/devopsapp"
CONFIG_DIR="/etc/$SERVICE_NAME"

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="$(dirname "$SCRIPT_DIR")"

echo "=========================================="
echo " DevOps Infrastructure Setup"
echo "=========================================="

# 1. Check root privileges
if [[ "$EUID" -ne 0 ]]; then
    echo "ERROR: Run this script with sudo."
    echo "Usage: sudo ./scripts/setup.sh"
    exit 1
fi

# 2. Validate operating system
if [[ ! -f /etc/os-release ]]; then
    echo "ERROR: Cannot identify operating system."
    exit 1
fi

source /etc/os-release
if [[ "$ID" != "ubuntu" ]]; then
    echo "ERROR: This setup script supports Ubuntu only."
    exit 1
fi
echo "Operating System: $PRETTY_NAME"

# 3. Verify systemd
if ! command -v systemctl >/dev/null 2>&1; then
    echo "ERROR: systemctl is not available."
    exit 1
fi

if [[ "$(ps -p 1 -o comm= | tr -d ' ')" != "systemd" ]]; then
    echo "ERROR: systemd is not running as PID 1."
    exit 1
fi
echo "Service Manager: systemd"

# 4. Verify required commands
for cmd in apt-get install useradd id runuser systemctl; do
    if ! command -v "$cmd" >/dev/null 2>&1; then
        echo "ERROR: Required command not found: $cmd"
        exit 1
    fi
done
echo "Pre-flight command checks: PASSED"

# 5. Verify project files
for file in app/app.py app/requirements.txt config/app.conf config/nginx/devops-app; do
    if [[ ! -f "$PROJECT_DIR/$file" ]]; then
        echo "ERROR: Required project file missing: $file"
        exit 1
    fi
done

# 6. Install system packages
echo "[1/8] Installing system packages..."
apt-get update
apt-get install -y python3 python3-venv nginx curl openssl dnsutils iputils-ping iproute2

# 7. Create dedicated service account
echo "[2/8] Checking service account..."
if ! id "$SERVICE_USER" >/dev/null 2>&1; then
    useradd --system --no-create-home \
        --shell /usr/sbin/nologin "$SERVICE_USER"
fi

# 8. Create application, config, and state directories
echo "[3/8] Preparing deployment directories..."
mkdir -p "$DEPLOY_DIR" "$STATE_DIR" "$CONFIG_DIR"

chown "$SERVICE_USER:$SERVICE_USER" "$DEPLOY_DIR" "$STATE_DIR"
chown "root:$SERVICE_USER" "$CONFIG_DIR"
chmod 750 "$DEPLOY_DIR" "$STATE_DIR" "$CONFIG_DIR"

# 9. Deploy application and external configuration
echo "[4/8] Deploying application and external configuration..."
install -o "$SERVICE_USER" -g "$SERVICE_USER" \
    -m 640 "$PROJECT_DIR/app/app.py" "$DEPLOY_DIR/app.py"

install -o "$SERVICE_USER" -g "$SERVICE_USER" \
    -m 640 "$PROJECT_DIR/app/requirements.txt" "$DEPLOY_DIR/requirements.txt"

install -o root -g "$SERVICE_USER" \
    -m 640 "$PROJECT_DIR/config/app.conf" "$CONFIG_DIR/app.conf"

if [[ ! -f "$CONFIG_DIR/app.env" ]]; then
    cat > "$CONFIG_DIR/app.env" <<ENV_EOF
APP_ENV=production
APP_PORT=8000
APP_CONFIG_PATH=$CONFIG_DIR/app.conf
ENV_EOF
fi
chown "root:$SERVICE_USER" "$CONFIG_DIR/app.env"
chmod 640 "$CONFIG_DIR/app.env"

if [[ ! -x "$DEPLOY_DIR/.venv/bin/python" ]]; then
    python3 -m venv "$DEPLOY_DIR/.venv"
fi

chown -R "$SERVICE_USER:$SERVICE_USER" "$DEPLOY_DIR/.venv"

runuser -u "$SERVICE_USER" -- env HOME="$STATE_DIR" \
    "$DEPLOY_DIR/.venv/bin/pip" install \
    -r "$DEPLOY_DIR/requirements.txt"

# 10. Install systemd service
echo "[5/8] Configuring systemd..."
cat > "/etc/systemd/system/$SERVICE_NAME.service" <<UNIT_EOF
[Unit]
Description=DevOps Company Infrastructure Flask Application
After=network.target

[Service]
Type=simple
User=$SERVICE_USER
Group=$SERVICE_USER
WorkingDirectory=$DEPLOY_DIR

Environment="HOME=$STATE_DIR"
Environment="PYTHONUNBUFFERED=1"
EnvironmentFile=$CONFIG_DIR/app.env

ExecStart=$DEPLOY_DIR/.venv/bin/gunicorn --workers 2 --bind 127.0.0.1:\${APP_PORT} app:app

Restart=on-failure
RestartSec=5

StandardOutput=journal
StandardError=journal

[Install]
WantedBy=multi-user.target
UNIT_EOF

systemctl daemon-reload
systemctl enable "$SERVICE_NAME"

# 11. Configure Nginx & TLS
echo "[6/8] Configuring Nginx..."
echo "Preparing HTTPS certificate..."

SSL_DIR="/etc/nginx/ssl"
SSL_KEY="$SSL_DIR/devops-app.key"
SSL_CERT="$SSL_DIR/devops-app.crt"

mkdir -p "$SSL_DIR"
if [[ ! -f "$SSL_KEY" || ! -f "$SSL_CERT" ]]; then
    openssl req -x509 -nodes -days 365 \
        -newkey rsa:2048 \
        -keyout "$SSL_KEY" \
        -out "$SSL_CERT" \
        -subj "/CN=localhost"
fi

chmod 600 "$SSL_KEY"
chmod 644 "$SSL_CERT"
echo "HTTPS certificate is ready."

install -o root -g root -m 644 \
    "$PROJECT_DIR/config/nginx/devops-app" \
    /etc/nginx/sites-available/devops-app

rm -f /etc/nginx/sites-enabled/devops-app
ln -s /etc/nginx/sites-available/devops-app \
    /etc/nginx/sites-enabled/devops-app

rm -f /etc/nginx/sites-enabled/default
nginx -t

# 12. Start services
echo "[7/8] Starting services..."
systemctl restart "$SERVICE_NAME"
systemctl enable --now nginx
systemctl reload nginx

# 13. Verify application health
echo "[8/8] Verifying application health..."
HEALTH_URL="https://localhost/health"
HEALTH_OK=false

for attempt in {1..10}; do
    if curl -kfsS --max-time 5 "$HEALTH_URL" >/dev/null; then
        HEALTH_OK=true
        break
    fi
    echo "Waiting for application... attempt $attempt/10"
    sleep 2
done

if [[ "$HEALTH_OK" != true ]]; then
    echo "ERROR: Application health check failed."
    echo "Check logs using: journalctl -u $SERVICE_NAME -n 50"
    exit 1
fi

echo
echo "=========================================="
echo " SETUP COMPLETED SUCCESSFULLY"
echo "=========================================="
echo "Application: $APP_NAME"
echo "Service: $SERVICE_NAME"
echo "Service User: $SERVICE_USER"
echo "Config Dir: $CONFIG_DIR"
echo "Deployment: $DEPLOY_DIR"
echo "Health URL: $HEALTH_URL"
echo
echo "Application health:"
curl -k -sS "$HEALTH_URL"
echo
