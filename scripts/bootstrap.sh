#!/bin/bash
# Bootstrap script for the webapp Auto Scaling Group.
# Rendered by Terraform (infra/compute.tf) via templatefile(), so the
# ${...} variables below are substituted at plan/apply time.
set -euxo pipefail

# --- Base packages ----------------------------------------------------------
dnf update -y
dnf install -y httpd jq

# --- Fetch DB credentials from Secrets Manager -------------------------------
SECRET_JSON=$(aws secretsmanager get-secret-value \
  --secret-id "${db_secret_arn}" \
  --region "${aws_region}" \
  --query SecretString --output text)

DB_USER=$(echo "$SECRET_JSON" | jq -r .username)
DB_PASS=$(echo "$SECRET_JSON" | jq -r .password)
DB_NAME=$(echo "$SECRET_JSON" | jq -r .dbname)

# Write app config (consumed by your application — placeholder here)
mkdir -p /etc/webapp
cat > /etc/webapp/config.env <<EOF
DB_HOST=${db_endpoint}
DB_USER=$${DB_USER}
DB_PASS=$${DB_PASS}
DB_NAME=$${DB_NAME}
APP_PORT=${app_port}
EOF
chmod 600 /etc/webapp/config.env

# --- Minimal demo web server + health check endpoint -------------------------
# Replace this section with your real application deployment (systemd unit,
# container pull, CodeDeploy hook, etc).
cat > /etc/httpd/conf.d/health.conf <<'EOF'
<Location /health>
  SetHandler default-handler
  Require all granted
</Location>
EOF

cat > /var/www/html/index.html <<EOF
<html>
  <head><title>webapp</title></head>
  <body>
    <h1>Hello from $(hostname -f)</h1>
    <p>Availability Zone: $(curl -s -H "X-aws-ec2-metadata-token: $(curl -s -X PUT "http://169.254.169.254/latest/api/token" -H "X-aws-ec2-metadata-token-ttl-seconds: 21600")" http://169.254.169.254/latest/meta-data/placement/availability-zone)</p>
  </body>
</html>
EOF

cat > /var/www/html/health <<'EOF'
OK
EOF

systemctl enable --now httpd

echo "Bootstrap complete." > /var/log/webapp-bootstrap.log
