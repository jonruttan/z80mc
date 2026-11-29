{
  for (i=1; i<=NF;) {
    label=$i++; if (i>NF) break
    addr =$i++; exec=0
    if (i<=NF && $i=="E") { exec=1; i++ }
    if (label ~ /^[A-Za-z_][A-Za-z0-9_]*$/ && addr ~ /^[A-F0-9]{4}$/)
      printf "%-20s EQU 0%sH%s\n", label, addr, (exec ? " ; exec" : "")
  }
}
