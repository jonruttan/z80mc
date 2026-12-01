# hexjoin.awk -- join Intel HEX files into one image.
#
#	awk -f tools/src/hex/hexjoin.awk A.hex B.hex ... > OUT.hex
#
# The data records of every file go out as they are, then one end record.
# Two files that put a byte at the same address stop it with an error,
# since parts of one image must not overlap.

function hex(s,    i, n, c) {
	n = 0
	for (i = 1; i <= length(s); i++) {
		c = index("0123456789ABCDEF", toupper(substr(s, i, 1))) - 1
		n = n * 16 + c
	}
	return n
}

{ sub(/\r$/, "") }

/^:/ {
	len = hex(substr($0, 2, 2))
	addr = hex(substr($0, 4, 4))
	type = substr($0, 8, 2)
	if (type != "00")
		next
	for (i = 0; i < len; i++) {
		a = addr + i
		if (a in owner && owner[a] != FILENAME) {
			printf "hexjoin: %04X is in both %s and %s\n", a, owner[a], FILENAME > "/dev/stderr"
			bad = 1
			exit 1
		}
		owner[a] = FILENAME
	}
	print
}

END {
	if (!bad)
		print ":00000001FF"
}
