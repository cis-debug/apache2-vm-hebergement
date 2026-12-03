#!/bin/bash
set -e

SITE1="Eflyer"      # servi sur 80 (HTTP) et 443 (HTTPS)
SITE2="johndoe"     # servi sur 8080 (HTTP) et 8443 (HTTPS)
IP=$(hostname -I | awk '{print $1}')

sudo -v

echo "=== 1. Installation des paquets ==="
sudo apt update
sudo apt install -y openssh-server apache2 vsftpd curl openssl
sudo systemctl enable --now ssh
sudo systemctl enable --now vsftpd

echo "=== 2. Configuration de vsftpd ==="
sudo sed -i 's/^#\?write_enable=.*/write_enable=YES/' /etc/vsftpd.conf
sudo sed -i 's/^#\?local_enable=.*/local_enable=YES/' /etc/vsftpd.conf
sudo systemctl restart vsftpd

echo "=== 3. Vérification des dossiers ==="
for d in "$SITE1" "$SITE2"; do
  if [ ! -d "$HOME/$d" ]; then
    echo "ERREUR : $HOME/$d introuvable. Transfère-le puis relance le script."
    exit 1
  fi
done

echo "=== 4. Mise en place dans /var/www ==="
for d in "$SITE1" "$SITE2"; do
  sudo rm -rf "/var/www/$d"
  sudo mv "$HOME/$d" "/var/www/$d"
  sudo chown -R www-data:www-data "/var/www/$d"
  sudo find "/var/www/$d" -type d -exec chmod 755 {} \;
  sudo find "/var/www/$d" -type f -exec chmod 644 {} \;
done

echo "=== 5. Ports d'écoute ==="
for p in 8080 8443; do
  grep -qx "Listen $p" /etc/apache2/ports.conf || echo "Listen $p" | sudo tee -a /etc/apache2/ports.conf > /dev/null
done

echo "=== 6. Certificat auto-signé ==="
sudo a2enmod ssl
if [ ! -f /etc/ssl/certs/apache-selfsigned.crt ]; then
  sudo openssl req -x509 -nodes -days 365 -newkey rsa:2048 \
    -keyout /etc/ssl/private/apache-selfsigned.key \
    -out /etc/ssl/certs/apache-selfsigned.crt \
    -subj "/CN=$IP" -addext "subjectAltName=IP:$IP"
fi

echo "=== 7. VirtualHosts ==="
CERT="/etc/ssl/certs/apache-selfsigned.crt"
KEY="/etc/ssl/private/apache-selfsigned.key"

make_vhost() {  # nom, dossier, port, ssl(0/1)
  local name=$1 dir=$2 port=$3 ssl=$4 file
  if [ "$ssl" = "1" ]; then file="/etc/apache2/sites-available/${name}-ssl.conf"
  else file="/etc/apache2/sites-available/${name}.conf"; fi
  {
    echo "<VirtualHost *:$port>"
    echo "    ServerName ${name}.local"
    echo "    DocumentRoot /var/www/$dir"
    if [ "$ssl" = "1" ]; then
      echo "    SSLEngine on"
      echo "    SSLCertificateFile $CERT"
      echo "    SSLCertificateKeyFile $KEY"
    fi
    echo "    <Directory /var/www/$dir>"
    echo "        Require all granted"
    echo "    </Directory>"
    echo "</VirtualHost>"
  } | sudo tee "$file" > /dev/null
}

make_vhost eflyer  "$SITE1" 80   0
make_vhost eflyer  "$SITE1" 443  1
make_vhost johndoe "$SITE2" 8080 0
make_vhost johndoe "$SITE2" 8443 1

echo "ServerName localhost" | sudo tee /etc/apache2/conf-available/servername.conf > /dev/null
sudo a2enconf servername

echo "=== 8. Activation ==="
sudo a2dissite 000-default.conf || true
sudo a2ensite eflyer.conf eflyer-ssl.conf johndoe.conf johndoe-ssl.conf
sudo apache2ctl configtest
sudo systemctl restart apache2

if sudo ufw status | grep -q "Status: active"; then
  sudo ufw allow 22/tcp
  sudo ufw allow 21/tcp
  sudo ufw allow 80,443,8080,8443/tcp
fi

echo ""
echo "=== TERMINÉ ==="
echo "$SITE1 : http://$IP         https://$IP"
echo "$SITE2 : http://$IP:8080    https://$IP:8443"
