#!/bin/sh
# Exercise the actual reload path with isolated TOML and stubbed router APIs.
set -e
cd "$(dirname "$0")/.."
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
sed "s|/tmp/etc/|$tmp/|g" files/telemt.init > "$tmp/init"
extra_command() { :; }
. "$tmp/init"
WAN_ELIGIBLE=1
MANUAL_STOP="$tmp/stopped"
config_load() { :; }
logger() { :; }
config_get_bool() {
    case "$1" in
        enabled) enabled=1 ;;
        auto_fw) auto_fw=${setting:-$4} ;;
    esac
}
config_get() { port=8443; }
ubus() { echo state; }
jsonfilter() {
    case "$4" in
        *.running) echo true ;;
        *.dest_port) echo "$active" ;;
        *) return 1 ;;
    esac
}
restart() { result=restart; }
generate_toml() { echo same > "$1"; }
check() {
    setting=$1 active=$2 result=hot
    generate_toml "$CONF"
    reload_service
    [ "$result" = "$3" ] || { echo "failed: $* ($result)"; exit 1; }
}
check '' '' hot
check '' 8443 restart
check 0 8443 restart
check 1 '' restart
check 1 8443 hot
check 1 9443 restart
check 0 '' hot
WAN_ELIGIBLE=0
check 1 8443 restart
check 1 '' hot
touch "$MANUAL_STOP"
check 1 '' hot
grep -q "option auto_fw '0'" files/telemt.config
grep -q 'config_get_bool auto_fw general auto_fw 0' files/telemt.init
echo 'WAN reload tests passed'
