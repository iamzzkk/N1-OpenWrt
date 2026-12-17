# Only interactive root sessions on a fresh installation. Preserve upgrades.
if [ "$(id -u)" = 0 ] && [ -t 0 ] && grep -q '^root::' /etc/shadow; then
    echo 'Set the root password before connecting this N1 to your LAN.'
    passwd root || exit 1
    grep -q '^root::' /etc/shadow && exit 1
fi
