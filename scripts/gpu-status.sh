#!/bin/sh
# Graphics driver check for Settings -> System (core/DriverStatus.js reads it).
# Tab-separated lines: gpu, card, lockdown, secureboot, nvidia, signer, blocked.
# Reads /sys only, plus modinfo and this boot's kernel log when allowed.
tab=$(printf '\t')
for dev in /sys/bus/pci/devices/*; do
    [ -r "$dev/class" ] || continue
    case $(cat "$dev/class") in
        0x03*) ;;
        *) continue ;;
    esac
    slot=${dev##*/}
    vendor=$(cat "$dev/vendor" 2>/dev/null)
    driver=""
    [ -L "$dev/driver" ] && driver=$(basename "$(readlink "$dev/driver")")
    name=""
    command -v lspci >/dev/null && name=$(lspci -s "$slot" 2>/dev/null | sed 's/^[^:]*:[^:]*: //')
    printf 'gpu%s%s%s%s%s%s%s%s\n' "$tab" "$slot" "$tab" "$vendor" "$tab" "$driver" "$tab" "$name"
done
for card in /sys/class/drm/card[0-9]*; do
    case ${card##*/} in *-*) continue ;; esac
    [ -L "$card/device/driver" ] && printf 'card%s%s\n' "$tab" "$(basename "$(readlink "$card/device/driver")")"
done
if [ -r /sys/kernel/security/lockdown ]; then
    mode=$(sed -n 's/.*\[\([a-z]*\)\].*/\1/p' /sys/kernel/security/lockdown)
    printf 'lockdown%s%s\n' "$tab" "${mode:-none}"
fi
sb=0
for f in /sys/firmware/efi/efivars/SecureBoot-*; do
    [ -r "$f" ] || continue
    # 4 bytes of attributes, then the value.
    [ "$(od -An -t u1 -j 4 -N 1 "$f" 2>/dev/null | tr -d ' ')" = 1 ] && sb=1
done
printf 'secureboot%s%s\n' "$tab" "$sb"
if modinfo -n nvidia >/dev/null 2>&1; then
    printf 'nvidia%s1\n' "$tab"
    printf 'signer%s%s\n' "$tab" "$(modinfo -F signer nvidia 2>/dev/null | head -n1)"
else
    printf 'nvidia%s0\n' "$tab"
fi
blocked=0
if command -v journalctl >/dev/null && journalctl -k -b --no-pager -q 2>/dev/null | grep -q 'Lockdown: .*unsigned module loading is restricted'; then
    blocked=1
fi
printf 'blocked%s%s\n' "$tab" "$blocked"
