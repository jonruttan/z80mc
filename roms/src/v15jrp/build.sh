#!/bin/sh
# build.sh -- build v15jrp, the firmware with the panel and the
# calculator, into out/.
#
#	sh build.sh
#
# It makes, with asmx (ASM=... names another):
#	out/v15jrp.hex	the EPROM: the firmware, the panel and the
#			calculator, joined
#	out/V15JRP.BIN	the same to run from RAM bank 15 (sdtools' fw)
#	out/card/	what goes on the SD card, and nothing else:
#		PANEL.HEX, the panel as a program for RAM, for any v1.5,
#		and the handbook as *.HLP *.HIX HELP.IDX
# and prints where each part lies and what room is left.  The parts are
# assembled apart, since their names would clash, and meet at the
# addresses in api.inc; hexjoin.awk refuses parts that overlap.

set -e
here=$(cd "$(dirname "$0")" && pwd)
top=$(cd "$here/../../.." && pwd)
out=$here/out
card=$out/card
ASM=${ASM:-asmx}
mkdir -p "$out"
# The card's files go in card/ only; clear what an older build left.
rm -rf "$card"
rm -f "$out"/PANEL.HEX "$out"/*.HLP "$out"/*.HIX "$out"/HELP.IDX
mkdir -p "$card"

# as DIR SOURCE NAME [ASM OPTIONS]: assemble DIR/SOURCE into out/NAME,
# with a listing, and stop if it has an error.
as() {
	dir=$1; src=$2; name=$3; shift 3
	lst=$out/${name%.*}.lst
	(cd "$here/$dir" && "$ASM" -e -w -C Z80 "$@" -o "$out/$name" -l "$lst" "$src" >/dev/null 2>&1) || true
	if ! grep -q '^00000 Total Error' "$lst"; then
		echo "build.sh: $dir/$src did not assemble; see $lst" >&2
		grep -B1 'Error' "$lst" | head -20 >&2
		exit 1
	fi
}

# sym LISTING NAME: the value of a symbol, from the listing's table.
sym() {
	awk -v n="$2" '{ for (i = 1; i < NF; i++) if ($i == n && $(i+1) ~ /^[0-9A-F][0-9A-F][0-9A-F][0-9A-F]$/) { print $(i+1); exit } }' "$1"
}

panel=../../../mon/src/panel
calc=../../../mon/src/calc

as firmware v15jrp.asm firmware.hex
as $panel panelrom.asm panelrom.hex
as $calc calcrom.asm calcrom.hex
awk -f "$top/tools/src/hex/hexjoin.awk" "$out/firmware.hex" "$out/panelrom.hex" "$out/calcrom.hex" > "$out/v15jrp.hex"

# asmx writes a binary without padding, so the panel's and the
# calculator's go in at their places in the firmware's, which api.inc
# gives: the listing has them.
porg=$(sym "$out/panelrom.lst" PNL_ORG)
corg=$(sym "$out/panelrom.lst" CALC_ORG)
as firmware v15jrp-bank15.asm firmware-bank15.bin -b 0-7FFFH
as $panel panelrom-bank15.asm panelrom-bank15.bin -b "${porg}H-7FFFH"
as $calc calcrom.asm calcrom.bin -b "${corg}H-7FFFH"
cp "$out/firmware-bank15.bin" "$out/V15JRP.BIN"
dd if="$out/panelrom-bank15.bin" of="$out/V15JRP.BIN" bs=1 seek=$((0x$porg)) conv=notrunc 2>/dev/null
dd if="$out/calcrom.bin" of="$out/V15JRP.BIN" bs=1 seek=$((0x$corg)) conv=notrunc 2>/dev/null

as $panel panel.asm PANEL.HEX
mv "$out/PANEL.HEX" "$card/PANEL.HEX"

awk -v splitdir="$card" -f "$top/tools/src/hlp/md2hlp.awk" "$top"/docs/handbook/0*.md >/dev/null 2>&1

fwend=$(sym "$out/firmware.lst" FWP_END)
fwtab=$(sym "$out/firmware.lst" FW_SPSAVE)
pend=$(sym "$out/panelrom.lst" CODEEND)
cend=$(sym "$out/calcrom.lst" CALC_END)
cvend=$(sym "$out/calcrom.lst" CALC_VEND)
vbase=$(sym "$out/panelrom.lst" VARBASE)
vend=$(sym "$out/panelrom.lst" VAREND)
cvars=$(sym "$out/panelrom.lst" CALC_VARS)
awk -v fe="$fwend" -v ft="$fwtab" -v po="$porg" -v pe="$pend" -v co="$corg" -v vb="$vbase" -v ve="$vend" -v cv="$cvars" -v ce="$cend" -v cve="$cvend" '
function h(s,   i, n, c) { n = 0; for (i = 1; i <= length(s); i++) { c = index("0123456789ABCDEF", substr(s, i, 1)) - 1; n = n * 16 + c }; return n }
BEGIN {
	printf "v15jrp\n"
	printf "  firmware    0000-%04X  %5d bytes, %4d free below its table for the panel at %s\n", h(fe) - 1, h(fe), h(ft) - h(fe), ft
	printf "  panel       %s-%04X  %5d bytes, %4d free below the calculator\n", po, h(pe) - 1, h(pe) - h(po), h(co) - h(pe)
	printf "  calculator  %s-%04X  %5d bytes, %4d free below 8000\n", co, h(ce) - 1, h(ce) - h(co), 32768 - h(ce)
	printf "  panel RAM   %s-%04X  %5d bytes, %4d free below the calculator RAM\n", vb, h(ve) - 1, h(ve) - h(vb), h(cv) - h(ve)
	printf "  calc RAM    %s-%04X  %5d bytes, %4d free below the stack at FA00\n", cv, h(cve) - 1, h(cve) - h(cv), 64000 - h(cve)
}'
echo "built in $out"
echo "for the SD card, copy everything in $card"
