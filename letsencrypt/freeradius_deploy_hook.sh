#!/usr/bin/env sh
set -eu

CERT_NAME="$(basename "${RENEWED_LINEAGE}")"

echo "Configuring permissions for FreeRADIUS to access Let's encrypt certificates."
chgrp freerad "/etc/letsencrypt/live/${CERT_NAME}/privkey.pem"
chgrp freerad -R "/etc/letsencrypt/archive/${CERT_NAME}"
chmod 755 "/etc/letsencrypt/archive"
chmod 750 "/etc/letsencrypt/archive/${CERT_NAME}"
chmod 640 "/etc/letsencrypt/archive/${CERT_NAME}"/*
chmod 755 "/etc/letsencrypt/live"
chmod 640 "/etc/letsencrypt/live/${CERT_NAME}/privkey.pem"
systemctl restart freeradius.service
