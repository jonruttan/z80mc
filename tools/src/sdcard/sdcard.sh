#!/bin/sh
# sdcard.sh -- build everything that goes on the Z80MC's SD card and
# copy it there, then eject the card.
#
#	sh tools/src/sdcard/sdcard.sh [-n] [-k] [CARD]
#
# CARD is the card's folder, /Volumes/NAME.  Left out, it is the one
# removable FAT volume that is mounted; with none, or more than one, the
# script stops and lists what it found.
#
#	-n	build, and say what would be copied, but copy nothing
#	-k	keep the card mounted afterwards
#
# What goes on the card:
#	CALC.HEX	the calculator (mon/src/calc/calc.asm)
#	RAIL.HEX	the railway (mon/src/rail/rail.asm)
#	DIM.HEX		dim (mon/src/dim/dim.asm)
#	PANEL.HEX	the panel, and the handbook as *.HLP *.HIX HELP.IDX:
#			roms/src/v15jrp/build.sh's out/card/
#	V15JRP.BIN	the firmware with the panel and the calculator, for
#			sdtools' fw, from the same build
#
# Files of the same name on the card are replaced; nothing else there is
# touched.  It never writes Z80MC_GO.HEX: that is the card's own loader.
# ASM=... names another assembler that takes asmx's options.

set -e
here=$(cd "$(dirname "$0")" && pwd)
top=$(cd "$here/../../.." && pwd)
ASM=${ASM:-asmx}

dry=0
keep=0
while getopts nk o; do
	case $o in
	n) dry=1 ;;
	k) keep=1 ;;
	*) sed -n '/^#	sh /p' "$0" | sed 's/^#	/usage: /' >&2; exit 2 ;;
	esac
done
shift $((OPTIND - 1))

# fat VOLUME: whether VOLUME is a removable FAT volume.
fat() {
	info=$(diskutil info "$1" 2>/dev/null) || return 1
	echo "$info" | grep -q 'File System Personality: *MS-DOS' &&
	echo "$info" | grep -Eq 'Removable Media: *(Removable|Yes)'
}

# The card: the one named, or the one removable FAT volume mounted.
if [ $# -gt 0 ]; then
	card=${1%/}
	[ -d "$card" ] || { echo "sdcard.sh: $card is not a folder" >&2; exit 1; }
else
	found=
	n=0
	for v in /Volumes/*; do
		[ -d "$v" ] && fat "$v" || continue
		found=$v
		n=$((n + 1))
	done
	if [ $n -ne 1 ]; then
		if [ $n -eq 0 ]; then
			echo "sdcard.sh: no SD card is mounted (no removable FAT volume in /Volumes)" >&2
		else
			echo "sdcard.sh: more than one card is mounted; name one:" >&2
			for v in /Volumes/*; do [ -d "$v" ] && fat "$v" && echo "	$v" >&2; done
		fi
		exit 1
	fi
	card=$found
fi

# Build.  The firmware's build makes out/card/; the programs are built
# into a folder of their own beside it.
sh "$top/roms/src/v15jrp/build.sh" >/dev/null
fw=$top/roms/src/v15jrp/out
progs=$here/out
rm -rf "$progs"
mkdir -p "$progs"

# prog DIR SOURCE NAME: assemble mon/src/DIR/SOURCE into out/NAME.
prog() {
	lst=$progs/${3%.*}.lst
	(cd "$top/mon/src/$1" && "$ASM" -e -w -C Z80 -o "$progs/$3" -l "$lst" "$2" >/dev/null 2>&1) || true
	if ! grep -q '^00000 Total Error' "$lst"; then
		echo "sdcard.sh: mon/src/$1/$2 did not assemble; see $lst" >&2
		grep -B1 'Error' "$lst" | head -20 >&2
		exit 1
	fi
	rm -f "$lst"
}
prog calc calc.asm CALC.HEX
prog rail rail.asm RAIL.HEX
prog dim dim.asm DIM.HEX
cp "$fw/V15JRP.BIN" "$progs/"

# Copy.  -X leaves out the Mac's extended attributes, which on a FAT
# card would become ._ files beside each one.
for f in "$progs"/* "$fw"/card/*; do
	name=$(basename "$f")
	[ "$name" = Z80MC_GO.HEX ] && continue
	if [ -e "$card/$name" ]; then what=replace; else what=new; fi
	if [ $dry = 1 ]; then
		printf '  would copy  %-12s %6d bytes  (%s)\n' "$name" "$(wc -c < "$f")" "$what"
	else
		cp -X "$f" "$card/$name"
		printf '  copied      %-12s %6d bytes  (%s)\n' "$name" "$(wc -c < "$f")" "$what"
	fi
done

if [ $dry = 1 ]; then
	echo "nothing copied to $card (-n)"
	exit 0
fi

sync
if [ $keep = 0 ] && fat "$card"; then
	diskutil eject "$card" >/dev/null && echo "ejected $card: take the card out"
else
	echo "$card is still mounted"
fi

cat <<'EOF'

On the Z80MC, with the card in:
  a program    at the SD menu (? >) type its name: CALC.HEX, RAIL.HEX,
               DIM.HEX or PANEL.HEX
  the firmware start the SD tools and type: fw V15JRP.BIN
               (it says RAM BANK 15; C opens the panel; reset goes back)
EOF
