# AGENTS.md

## Project description
This project is for configuring a FreeRADIUS server for use with both MS-CHAPv2 and EAP-TLS simultaneously.

## Commands
- Certificate status: `./show_certs.sh`
- Service status: `systemctl status freeradius.service`
- Logs on Windows client: `netsh wlan show wlanreport`
- Test connection to domain controller: `wbinfo --ping-dc`

## Locations
- Certificate: `/etc/freeradius/3.0/certs/cert.pem`
- Private key: `/etc/freeradius/3.0/certs/privkey.pem`
- CA certificate: `/usr/local/share/ca-certificates/CA_NAME.cer`
- FreeRADIUS logs: `/var/log/freeradius/radius.log`
