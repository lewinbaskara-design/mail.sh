#!/bin/bash

echo "[+] Update repositori dan menginstal paket Mail Server..."
apt update && DEBIAN_FRONTEND=noninteractive apt install -y dovecot-pop3d dovecot-imapd postfix roundcube

echo "[+] Mengonfigurasi Virtual Host mail.conf untuk Roundcube..."
cp /etc/apache2/sites-available/000-default.conf /etc/apache2/sites-available/mail.conf

cat << 'EOF' > /etc/apache2/sites-available/mail.conf
<VirtualHost *:80>
	ServerName mail.lab-smk.xyz
	ServerAdmin webmaster@lab-smk.xyz
	DocumentRoot /usr/share/roundcube

	ErrorLog ${APACHE_LOG_DIR}/error.log
	CustomLog ${APACHE_LOG_DIR}/access.log combined
</VirtualHost>
EOF

echo "[+] Mengatur konfigurasi /etc/roundcube/config.inc.php..."
if [ -f /etc/roundcube/config.inc.php ]; then
	python3 - << 'PYEOF'
path = "/etc/roundcube/config.inc.php"
with open(path, "r") as f:
    content = f.read()

import re
content = re.sub(r"\$config\['imap_host'\].*?;", r'$config[\'imap_host\'] = ["mail.lab-smk.xyz"];', content, flags=re.S)
content = re.sub(r"\$config\['smtp_host'\].*?;", r"$config['smtp_host'] = 'mail.lab-smk.xyz:25';", content, flags=re.S)

if "$config['imap_host']" not in content:
    content += '\n$config[\'imap_host\'] = ["mail.lab-smk.xyz"];\n'
if "$config['smtp_host']" not in content:
    content += "\n$config['smtp_host'] = 'mail.lab-smk.xyz:25';\n"

with open(path, "w") as f:
    f.write(content)
PYEOF
fi

echo "[+] Mengaktifkan situs mail.conf dan merestart layanan..."
/usr/sbin/a2ensite mail.conf
systemctl restart postfix
systemctl restart apache2
systemctl restart dovecot

echo "[✔] Konfigurasi Mail Server selesai!"
