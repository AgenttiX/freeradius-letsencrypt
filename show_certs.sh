#!/usr/bin/env bash
set -eu

if [ "${EUID}" -ne 0 ]; then
   echo "This script should be run as root."
   exit 1
fi

CONF_DIR="/etc/freeradius/3.0"
CERTS_DIR="${CONF_DIR}/certs"
CERT_FILE="${CERTS_DIR}/cert.pem"
PRIVKEY_FILE="${CERTS_DIR}/privkey.pem"

if [ -f "${CERT_FILE}" ]; then
  echo "Server certificate:"
  openssl x509 -noout -text -in "${CERT_FILE}"
  echo "Server certificate fingerprint: (you can verify this on a Windows client with \"netsh wlan show wlanreport\")"
  openssl x509 -noout -fingerprint -in "${CERT_FILE}"
  echo "Server certificate public key hash: (should match that of the private key)"
  openssl x509 -pubkey -noout -in "${CERT_FILE}" | openssl sha256
else
  echo "The server certificate was not (yet) found."
fi

if [ -f "${PRIVKEY_FILE}" ]; then
  echo "Private key status:"
  # "openssl pkey" supports both RSA and ECDSA keys, unlike "openssl rsa".
  openssl pkey -check -noout -in "${PRIVKEY_FILE}"
  echo "Private key public key hash: (should match that of the server certificate)"
  openssl pkey -pubout -in "${PRIVKEY_FILE}" | openssl sha256
else
  echo "The private key was not (yet) found."
fi
