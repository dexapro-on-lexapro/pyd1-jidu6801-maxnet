#!/bin/bash
set -euo pipefail
files="$1"
port="$(cd "$(dirname "$0")" && pwd)"
upstream=668dd4f5991acff7bcf81a0968e11b6954769630
scratch="$(mktemp -d)"
trap 'rm -r "$scratch"' EXIT
archive="$scratch/maxnet.tar.gz"
curl --fail --silent --show-error --location --retry 3 --output "$archive" \
    "https://codeload.github.com/ohhmax/maxnet/tar.gz/$upstream"
printf '%s  %s\n' ca681995f214533fa5de84036713a24961ac573eb5014cfcdaf26a730588444b "$archive" | sha256sum -c -
tar -xzf "$archive" -C "$scratch" --strip-components=1
web="$scratch/files/www"
install -d "$files/www/assets" "$files/www/cgi-bin" "$files/usr/lib/maxnet"
install -m 0644 "$web/assets/"*.css "$web/assets/"*.js "$files/www/assets/"
install -m 0644 "$web/"{favicon,icons}.svg "$files/www/"
install -D -m 0644 "$scratch/LICENSE" "$files/usr/share/licenses/maxnet/LICENSE"
install -m 0644 "$port/preview.css" "$files/www/pyd1-preview.css"
install -m 0644 "$port/session.sh" "$files/usr/lib/maxnet/pyd1-session.sh"
install -m 0644 "$scratch/files/usr/lib/maxnet/"{net_helpers.sh,conntrack_common.awk,status_clients.awk} \
    "$files/usr/lib/maxnet/"
install -m 0755 "$port/"{auth,health} "$files/www/cgi-bin/"
install -m 0644 "$web/cgi-bin/lib/ip_validate.sh" "$files/usr/lib/maxnet/ip_validate.sh"
printf '%s\n' 'VERSION=2.2.68' > "$files/etc/maxnet_version"

for endpoint in status network wifi device_info logs; do
    # The original CGI remains outside the document root. Only the
    # HTTPS read-only dispatcher can reach it from the browser.
    sed -e 's|^\. /www/cgi-bin/lib/auth_check.sh .*|. /usr/lib/maxnet/pyd1-session.sh|' \
        -e 's|^\. /www/cgi-bin/lib/ip_validate.sh .*|. /usr/lib/maxnet/ip_validate.sh|' \
        "$web/cgi-bin/$endpoint" > "$files/usr/lib/maxnet/$endpoint"
    grep -Fq '. /usr/lib/maxnet/pyd1-session.sh' "$files/usr/lib/maxnet/$endpoint"
    install -m 0755 "$port/read-only-cgi" "$files/www/cgi-bin/$endpoint"
done

python3 - "$web/index.html" "$files/www/index.html" "$files/www/assets" <<'PY'
from pathlib import Path
import sys

source, page, assets = map(Path, sys.argv[1:])
original = source.read_text()
assert original.count('</head>') == original.count('</body>') == 1
page.write_text(original.replace(
    '</head>', '<meta name="pyd1-ui" content="maxnet">\n<link rel="stylesheet" href="/pyd1-preview.css">\n</head>'
).replace('</body>', '''<aside id="pyd1-preview">
  <strong>PYD1 MaxNet preview</strong>
  <span>Dashboard and read-only status</span>
  <a href="/cgi-bin/luci/">Set a root password or edit settings in LuCI</a>
</aside>
</body>'''))
for bundle in assets.glob('*.js'):
    script = bundle.read_text()
    script = script.replace('No router password is set. Leave this field blank and log in as root.',
                            'Set a root password in LuCI to sign in.')
    script = script.replace('No password set - leave blank', 'Set the root password in LuCI first')
    bundle.write_text(script)
PY
