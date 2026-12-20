#!/bin/bash
# Regression for luci-app-telemt#46. Exercise the real TOML generator on
# OpenWrt's /var -> tmp layout without touching the host's service or UCI.
set -eo pipefail
cd "$(dirname "$0")/.."
root=$(mktemp -d)
trap 'rm -rf "$root"' EXIT
mkdir -p "$root/tmp/etc"
ln -s tmp "$root/var"
sed -e "s|/tmp/|$root/tmp/|g" -e "s|/var/|$root/var/|g" files/telemt.init > "$root/init"
extra_command() { :; }
. "$root/init"
validate_listeners() {
    listen_ipv4=1 listen_ipv6=0 bind4=127.0.0.1 pp4=0 pp6=0 WAN_ELIGIBLE=1
}
logger() { :; }
uci() { :; }
config_load() { :; }
config_list_foreach() { :; }
config_get() {
    local key="CONFIG_${2}_$3"
    printf -v "$1" %s "${!key:-$4}"
}
config_get_bool() { config_get "$@"; }
config_foreach() {
    if [ "$2" = user ]; then
        "$1" original || :
        if [ "$extra" = 1 ]; then "$1" temporary || :; fi
    fi
}
ubus() { echo state; }
jsonfilter() {
    case "$4" in
        *.running) echo true ;;
        *.dest_port) echo "$active" ;;
        *) return 1 ;;
    esac
}
restart() { action=restart; }
CONFIG_general_enabled=1
CONFIG_general_metrics_allow_lan=0
CONFIG_original_secret=00112233445566778899aabbccddeeff
CONFIG_temporary_secret=ffeeddccbbaa99887766554433221100
extra=0
generate_toml "$CONF" || exit 1
cp "$CONF" "$root/original"
check() {
    CONFIG_general_auto_fw=$1 active=$2 action=hot
    reload_service || exit 1
    if [ "$action" != "$3" ] || [ ! -s "$CONF" ]; then
        echo "FAIL auto_fw=$1 active=$2 expected=$3 got=$action" >&2
        exit 1
    fi
}
check 0 '' hot
check 1 '' restart
check 1 8443 hot
check 0 8443 restart
check 0 '' hot
cmp "$root/original" "$CONF"
extra=1
check 0 '' hot
grep -q '^temporary = "' "$CONF"
extra=0
check 0 '' hot
cmp "$root/original" "$CONF"
CONFIG_general_metrics_port=8443
if reload_service; then echo "Invalid config accepted"; exit 1; fi
cmp "$root/original" "$CONF"
echo 'TOML reload, user add/remove, WAN and failed generation passed'
