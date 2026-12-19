#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
validate() { ucode files/telemt-listeners.uc "$@"; }
reject() {
    if validate "$@" >/dev/null 2>&1; then echo "Unexpected accept: $*" >&2; exit 1; fi
}
validate 1 0.0.0.0 0 0 :: 0 '' 1000 '' | grep -q '^1 '
validate 1 127.0.0.1 1 1 ::1 1 '127.0.0.1 ::1' 1000 ::1 | grep -q '^0 .*127.0.0.1/32.*::1/128'
validate 1 127.0.0.1 1 1 :: 0 '127.0.0.1/32' 1000 '' | grep -q '^1 '
validate 1 192.0.2.2 1 0 :: 0 '192.0.2.0/24' 1000 192.0.2.2 | grep -q '^1 '
reject 1 192.0.2.2 0 0 :: 0 '' 1000 ''
reject 1 ::1 0 0 :: 0 '' 1000 ::1
reject 1 127.0.0.1 1 0 :: 0 127.0.0.1 0 ''
reject 1 127.0.0.1 1 1 ::1 1 127.0.0.1 1000 ::1
for invalid in '' '0.0.0.0/0' '127.0.0.2/24' '::1/128' 'nonsense' '127.0.0.1/33'; do
    reject 1 127.0.0.1 1 0 :: 0 "$invalid" 1000 ''
done
echo 'Listener checks passed'
