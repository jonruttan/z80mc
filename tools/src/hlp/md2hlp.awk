# md2hlp.awk: turn the handbook's Markdown into the front panel's HELP
# outline (.HLP), checking the handbook on the way.
#
# Source format (docs/handbook/README.md says more):
#   # Domain {NAME}        ## Topic {NAME}        ### Sub-topic {NAME}
#   ```panel               lines of panel text, one HELP text line each
#   ...
#   ```
#   <!-- ops: 1.. ed1.0 -->  opcode link keys for the heading above
# Everything else is prose for reading on a computer and is ignored.
#
# Outline format, as the panel reads it from the SD card:
#   a line starting '*' is a heading, nested under the nearest heading
#   above it that is indented less; any other line is text under the
#   heading above it; blank lines and lines starting ';' are skipped.
#   A line ';@ KEY KEY ...' straight after a heading lists the opcodes
#   that page explains, for the disassembler to link to; readers that do
#   not know keys skip it as a comment.
#
# Address and port keys go on the same line: aXXXX is a ROM entry point
# or a RAM cell (four hex digits), pXX a port (two).
#
# Opcode key: an optional prefix (cb ed dd fd ddcb fdcb), then the three
# octal digits x y z of the opcode byte, each 0-7, '.' for any, or a set
# such as [0246] or [4-7]. The key covering the fewest opcodes wins, the
# first in file order on a tie; a dd/fd form with no key of its own uses
# its HL page (dd176 -> 176), and a ddcb/fdcb form its cb page.
#
# Run it from the top of the repository, with the files in order:
#   awk -f tools/src/hlp/md2hlp.awk docs/handbook/0*.md > HELP.HLP
#   awk -v splitdir=out -f tools/src/hlp/md2hlp.awk docs/handbook/0*.md
#   awk -v check=1 -f tools/src/hlp/md2hlp.awk docs/handbook/0*.md
# Options, each given with -v:
#   splitdir=DIR  write one DOMAIN.HLP per domain into DIR, DOMAIN.HIX
#                 beside each (its headings' index, so the panel need not
#                 read the whole file to open it), and HELP.IDX,
#                 a line "KEY DOMAIN N" for every link key, N being the
#                 heading's number in that file from 0; all instead of the
#                 whole outline to standard output (not split=, which awk
#                 keeps for its split() function)
#   check=1       only report: the messages, then a summary, all on
#                 standard error; write nothing
#   strict=1      treat warnings as errors
#   opmap=1       print each documented opcode and the page its keys
#                 choose; write nothing
#   opcmd=CMD     the command that lists the documented opcodes, one per
#                 line, tab-separated: prefix ('-' for none), x, y, z,
#                 mnemonic (default: awk -v list=1 -f tools/src/hlp/opcodes.awk)
# The outline has CR LF line ends. Warnings and errors go to standard
# error; after an error (or a warning, with strict=1) nothing is written
# and the exit status is 1.
#
# Portable awk: the same under BSD awk and gawk --posix.

BEGIN {
    NAME_MAX = 6            # digits beside the tree line
    LINE_FIT = 7            # the reader's width: a longer line must be slid
    LINE_LONG = 300         # a paragraph longer than this is a long slide
    LINE_MAX = 500          # the longest paragraph: about 70 slides
    PAGE_MAX = 8            # text lines on a page before it is a long walk
    MENU_MAX = 10           # entries in a menu; it has no wrap and no jump
    FILE_MAX = 255          # headings the panel indexes in one .HLP file
    HARD = "KMVWX"          # letters the seven-segment font draws badly

    # Letters spelled out, so that no locale can stretch a range.
    UPPER = "ABCDEFGHIJKLMNOPQRSTUVWXYZ"
    LOWER = "abcdefghijklmnopqrstuvwxyz"
    # ASCII whitespace, as Python's \s, strip() and split() take it.
    WS = "[ \t\013\014\r\034\035\036\037]"
    # Python's splitlines() ends a line at each of these: CR (a CR LF pair
    # is one end), VT, FF, FS, GS, RS and, in UTF-8, NEL, LS and PS.
    NSEP = split("\r,\013,\014,\034,\035,\036,\302\205,\342\200\250,\342\200\251", LINESEP, ",")

    FENCE_INFO = "^" WS "*[" UPPER LOWER "0123456789_-]*" WS "*$"
    OPS_OPEN = "^" WS "*<!--" WS "*ops:"
    OPS_CLOSE = "-->" WS "*$"
    NAME_AT_END = "[{][^{}]*[}]" WS "*$"

    LEVEL_NAME[1] = "domains"; LEVEL_NAME[2] = "topics"
    LEVEL_NAME[3] = "sub-topics"; LEVEL_NAME[4] = "level-4 headings"
    LEVEL_NAME[5] = "level-5 headings"
    # The page a dd/fd or ddcb/fdcb form falls back to.
    FALLBACK["dd"] = ""; FALLBACK["fd"] = ""
    FALLBACK["ddcb"] = "cb"; FALLBACK["fdcb"] = "cb"
    # The opcode list ends with this line only if its command succeeded.
    LIST_END = "-- end of opcodes --"

    for (i = 1; i < 128; i++)
        ORD[sprintf("%c", i)] = i
    # Some awks count UTF-8 text in characters, others in bytes; in bytes,
    # chars() skips the continuation bytes, 0x80-0xBF.
    BYTES = length("\303\251") == 2
    if (BYTES)
        for (i = 128; i < 192; i++)
            UTF8_CONT[sprintf("%c", i)] = 1

    if (opcmd == "")
        opcmd = "awk -v list=1 -f tools/src/hlp/opcodes.awk"
    nfiles = 0
    for (i = 1; i < ARGC; i++)
        if (ARGV[i] != "")
            files[++nfiles] = ARGV[i]
    if (nfiles == 0) {
        print "usage: awk [-v splitdir=DIR] [-v check=1] [-v strict=1] [-v opmap=1]" \
            " -f md2hlp.awk FILE..." > "/dev/stderr"
        exit 2
    }

    nerr = 0; nwarn = 0     # the messages, kept to print warnings first
    nnodes = 0              # headings; node 0 is the root above them
    level[0] = 0; title[0] = ""; name[0] = ""
    top = 0; stack[0] = 0   # the headings open above the current line
    nopc = 0; ntie = 0; ncovered = 0

    for (f = 1; f <= nfiles; f++)
        parse(files[f])
    check_tree(0)
    covered = check_ops()

    if (opmap) {
        if (nopc == 0) {
            print "opcodes: error: cannot list the opcodes (" oplist_problem ")" > "/dev/stderr"
            exit 1
        }
        for (o = 1; o <= nopc; o++)
            printf "%-8s %-16s %s\n", op_text[o], op_mn[o], (chosen[o] ? path[chosen[o]] : "-")
        exit 0
    }

    for (i = 1; i <= nwarn; i++)
        print warns[i] > "/dev/stderr"
    for (i = 1; i <= nerr; i++)
        print errs[i] > "/dev/stderr"
    failed = nerr > 0 || (strict && nwarn > 0)

    if (check) {
        nlines = 0; longest = 0
        count_tree(0)
        parts = ""
        for (lv = 1; lv <= 5; lv++)
            if (lvcount[lv])
                parts = parts (parts == "" ? "" : ", ") lvcount[lv] " " LEVEL_NAME[lv]
        print parts "; " nlines " panel lines, longest " longest > "/dev/stderr"
        print nwide " of them over " LINE_FIT " characters; " nslides " slides to read every line to its end" > "/dev/stderr"
        if (covered)
            print ncovered " of " nopc " documented opcodes have a page" > "/dev/stderr"
        print nerr " errors, " nwarn " warnings" > "/dev/stderr"
        exit failed
    }
    if (failed)
        exit 1

    if (splitdir != "") {
        if (system("mkdir -p " shell_quote(splitdir)) != 0)
            exit 1
        IDX = splitdir (splitdir ~ /\/$/ ? "" : "/") "HELP.IDX"
        printf "" > IDX
        for (i = 1; i <= nkids[0]; i++) {
            OUT = splitdir (splitdir ~ /\/$/ ? "" : "/") file_name(kid[0, i])
            idxdom = file_name(kid[0, i]); sub(/\.HLP$/, "", idxdom)
            idxn = 0; hixn = 0; outbytes = 0
            write_header()
            emit(kid[0, i], 0)
            close(OUT)
            hix = OUT; sub(/\.HLP$/, ".HIX", hix)
            write_hix(hix)
        }
        close(IDX)
    } else {
        OUT = ""
        write_header()
        for (i = 1; i <= nkids[0]; i++)
            emit(kid[0, i], 0)
    }
    exit 0
}

function err(where, msg) { errs[++nerr] = where ": error: " msg }
function warn(where, msg) { warns[++nwarn] = where ": warning: " msg }

# ---- Reading the Markdown ----

function parse(path,    rec, got, lines, nl, i, n) {
    fence = ""              # the fence string while inside a code block
    panel = 0               # the node taking panel lines, or 0
    n = 0
    while ((got = (getline rec < path)) > 0) {
        nl = split_lines(rec, lines)
        for (i = 1; i <= nl; i++)
            parse_line(lines[i], path ":" (++n))
    }
    if (got < 0) {
        print path ": error: cannot read the file" > "/dev/stderr"
        exit 1
    }
    close(path)
    if (fence != "")
        err(path ":" n, "code block not closed")
}

# Split one record (a line up to LF) where Python's splitlines() would.
function split_lines(rec, out,    i) {
    if (substr(rec, length(rec)) == "\r")
        rec = substr(rec, 1, length(rec) - 1)
    for (i = 1; i <= NSEP; i++)
        if (index(rec, LINESEP[i]))
            rec = replace_all(rec, LINESEP[i], "\n")
    if (rec == "") {
        out[1] = ""
        return 1
    }
    return split(rec, out, "\n")
}

function replace_all(s, from, to,    out, i) {
    out = ""
    while ((i = index(s, from)) > 0) {
        out = out substr(s, 1, i - 1) to
        s = substr(s, i + length(from))
    }
    return out s
}

function parse_line(line, where,    t, c, rest, lv, ttl, nm, node) {
    # Inside a code block, look only for its end, and take panel lines.
    if (fence != "") {
        t = strip(line)
        c = substr(fence, 1, 1)
        if (length(t) >= length(fence) && t ~ ("^" c "+$")) {
            fence = ""
            panel = 0
        } else if (panel)
            take_panel_line(panel, line, where)
        return
    }

    # A fence of ``` or ~~~ opens a code block; a 'panel' one is the
    # short form for the display.
    if (match(line, /^(```+|~~~+)/)) {
        rest = substr(line, RLENGTH + 1)
        if (rest ~ FENCE_INFO) {
            fence = substr(line, 1, RLENGTH)
            if (strip(rest) == "panel") {
                node = stack[top]
                if (node == 0)
                    err(where, "panel block before any heading")
                else {
                    if (++panels[node] > 1)
                        err(where, "second panel block under '" title[node] "'")
                    panel = node
                }
            }
            return
        }
    }

    # <!-- ops: KEY ... --> gives the opcode keys of the heading above.
    if (match(line, OPS_OPEN)) {
        rest = substr(line, RLENGTH + 1)
        if (match(rest, OPS_CLOSE)) {
            node = stack[top]
            if (node == 0)
                err(where, "opcode keys before any heading")
            else if (hasops[node])
                err(where, "second ops line under '" title[node] "'")
            else
                take_ops(node, substr(rest, 1, RSTART - 1), where)
            return
        }
    }

    # A heading is 1-5 '#', whitespace, the title and {NAME} at the end.
    # Up to six '#' and whitespace without a {NAME} is a mistake.
    if (match(line, /^#+/) && substr(line, RLENGTH + 1, 1) ~ ("^" WS "$")) {
        lv = RLENGTH
        if (lv <= 5) {
            rest = substr(line, lv + 1)
            sub("^" WS "+", "", rest)
            if (match(rest, NAME_AT_END)) {
                ttl = substr(rest, 1, RSTART - 1)
                sub(WS "+$", "", ttl)
                nm = substr(rest, RSTART + 1)
                sub("[}]" WS "*$", "", nm)
                add_heading(lv, ttl, strip(nm), where)
                return
            }
        }
        if (lv <= 6)
            err(where, "heading without a {NAME}")
    }
}

function add_heading(lv, ttl, nm, where,    parent, node, i) {
    check_name(nm, where)
    while (level[stack[top]] >= lv)
        top--
    parent = stack[top]
    if (lv > level[parent] + 1)
        err(where, "'" ttl "' skips a level under '" or_top(title[parent]) "'")
    node = ++nnodes
    level[node] = lv; title[node] = ttl; name[node] = nm; where_of[node] = where
    for (i = 1; i <= nkids[parent]; i++)
        if (name[kid[parent, i]] == nm) {
            err(where, "menu name " repr(nm) " used twice under '" or_top(title[parent]) "'")
            break
        }
    kid[parent, ++nkids[parent]] = node
    stack[++top] = node
}

function or_top(t) { return t == "" ? "the top" : t }

function check_name(nm, where,    hard, i, c) {
    if (nm == "") {
        err(where, "empty menu name")
        return
    }
    if (chars(nm) > NAME_MAX)
        err(where, "menu name " repr(nm) " is " chars(nm) " characters (most is " NAME_MAX ")")
    if (nm ~ ("[" LOWER "]"))
        warn(where, "menu name " repr(nm) " is not in capitals")
    hard = ""
    for (i = 1; i <= length(HARD); i++) {
        c = substr(HARD, i, 1)
        if (index(nm, c) || index(nm, tolower(c)))
            hard = hard c
    }
    if (hard != "")
        warn(where, "menu name " repr(nm) " has " hard ", which draw badly")
    c = substr(nm, 1, 1)
    if (c == "*" || c == ";" || !printable(nm))
        err(where, "menu name " repr(nm) " has a character the outline cannot carry")
}

function take_panel_line(node, line, where,    t, c) {
    t = strip(line)
    if (t == "")
        return
    if (line ~ ("^" WS))
        warn(where, "panel line " repr(t) " is indented; the reader drops the indent")
    c = substr(t, 1, 1)
    if (c == "*" || c == ";") {
        err(where, "panel line " repr(t) " starts with " repr(c))
        return
    }
    if (!printable(t)) {
        err(where, "panel line " repr(t) " has a character the font does not have")
        return
    }
    if (length(t) > LINE_MAX) {
        err(where, "panel line of " length(t) " characters, starting " repr(substr(t, 1, 20)) " (most is " LINE_MAX ")")
        return
    }
    if (length(t) > LINE_LONG)
        warn(where, "panel line of " length(t) " characters, starting " repr(substr(t, 1, 20)) " (reads well up to " LINE_LONG ")")
    pl[node, ++npanel[node]] = t
}

# Each key keeps its text, its prefix and its three digit sets.
function take_ops(node, text, where,    keys, nk, i, k, pre, sets, n) {
    nk = split(strip(text), keys, WS "+")
    hasops[node] = 1
    if (nk == 0)
        err(where, "empty ops line")
    for (i = 1; i <= nk; i++) {
        k = keys[i]
        # An address or a port: kept as written, in capitals after the letter.
        if (k ~ /^a[0-9A-Fa-f][0-9A-Fa-f][0-9A-Fa-f][0-9A-Fa-f]$/ || k ~ /^p[0-9A-Fa-f][0-9A-Fa-f]$/) {
            adrkeys[node] = adrkeys[node] " " substr(k, 1, 1) toupper(substr(k, 2))
            continue
        }
        pre = match(k, /^(ddcb|fdcb|cb|ed|dd|fd)/) ? substr(k, 1, RLENGTH) : ""
        if (digit_sets(substr(k, length(pre) + 1), sets) != 3) {
            err(where, "opcode key " repr(k) " is not prefix + three octal digits")
            continue
        }
        if (sets[1] == "" || substr(sets[1], length(sets[1])) + 0 > 3) {
            err(where, "opcode key " repr(k) ": the first digit, x, is 0-3")
            continue
        }
        n = ++nops[node]
        optext[node, n] = k; oppre[node, n] = pre
        opx[node, n] = sets[1]; opy[node, n] = sets[2]; opz[node, n] = sets[3]
    }
}

# Read the digits of a key into sets[1..], each a string of the digits
# it allows, in order: '.' is 01234567, [4-7] is 4567. Returns how many
# digits there are, or -1 if the text is not digits.
function digit_sets(s, sets,    n, c, j) {
    n = 0
    while (s != "") {
        c = substr(s, 1, 1)
        if (c == "[") {
            j = index(s, "]")
            if (j < 3 || substr(s, 2, j - 2) !~ /^[01234567-]+$/)
                return -1
            sets[++n] = expand_set(substr(s, 2, j - 2))
            s = substr(s, j + 1)
        } else if (index("01234567.", c)) {
            sets[++n] = (c == ".") ? "01234567" : c
            s = substr(s, 2)
        } else
            return -1
    }
    return n
}

# The digits inside [...], read as single digits and ranges a-b, with any
# other '-' skipped; a backward range such as 7-4 gives nothing.
function expand_set(s,    has, a, b, v, out) {
    while (s != "") {
        a = substr(s, 1, 1)
        if (a == "-") {
            s = substr(s, 2)
            continue
        }
        b = a
        if (substr(s, 2, 1) == "-" && substr(s, 3, 1) ~ /^[01234567]$/) {
            b = substr(s, 3, 1)
            s = substr(s, 4)
        } else
            s = substr(s, 2)
        for (v = a + 0; v <= b + 0; v++)
            has[v] = 1
    }
    out = ""
    for (v = 0; v < 8; v++)
        if (v in has)
            out = out v
    return out
}

function check_tree(node,    i, c) {
    for (i = 1; i <= nkids[node]; i++) {
        c = kid[node, i]
        if (nkids[c] == 0 && npanel[c] == 0)
            err(where_of[c], "'" title[c] "' has no panel text")
        if (npanel[c] > PAGE_MAX)
            warn(where_of[c], "'" title[c] "' has " npanel[c] " panel lines (a page reads well up to " PAGE_MAX ")")
        if (nkids[c] > MENU_MAX)
            warn(where_of[c], "'" title[c] "' has " nkids[c] " entries in its menu (a menu reads well up to " MENU_MAX ")")
        if (level[c] == 1 && count_nodes(c) > FILE_MAX)
            err(where_of[c], "'" title[c] "' has " count_nodes(c) " headings; the panel indexes " FILE_MAX " in a file")
        check_tree(c)
    }
}

# How many headings a domain's own file holds: itself and all below it.
function count_nodes(node,    i, n) {
    n = 1
    for (i = 1; i <= nkids[node]; i++)
        n += count_nodes(kid[node, i])
    return n
}

# ---- Opcode coverage ----

# Read the documented opcodes from opcmd. Returns 1, or 0 with the
# reason in oplist_problem.
function load_opcodes(    cmd, line, f, ok, bad) {
    cmd = "(" opcmd ") && echo '" LIST_END "'"
    ok = 0; bad = 0; nopc = 0
    while ((cmd | getline line) > 0) {
        if (line == LIST_END) {
            ok = 1
            continue
        }
        if (line !~ /^(-|cb|ed|dd|fd|ddcb|fdcb)\t[0123]\t[01234567]\t[01234567]\t[^\t]+$/) {
            if (!bad)
                bad = nopc + 1
            continue
        }
        split(line, f, "\t")
        if (f[1] == "-")
            f[1] = ""
        nopc++
        op_pre[nopc] = f[1]
        op_xyz[nopc] = f[2] SUBSEP f[3] SUBSEP f[4]
        op_key[nopc] = f[1] SUBSEP op_xyz[nopc]
        op_text[nopc] = f[1] f[2] f[3] f[4]
        op_mn[nopc] = f[5]
        known[op_key[nopc]] = 1
    }
    close(cmd)
    if (bad)
        oplist_problem = "line " bad " from '" opcmd "' is not prefix, x, y, z, mnemonic"
    else if (!ok)
        oplist_problem = "'" opcmd "' failed"
    else if (nopc == 0)
        oplist_problem = "'" opcmd "' gave no opcodes"
    else
        return 1
    nopc = 0
    return 0
}

# Pages are the headings with keys, in file order, each with its path of
# names. For every opcode a key covers, best_size and best_node keep the
# smallest key and its page; a later page with a key as small is a tie.
# Then chosen[o] is the page each documented opcode goes to, or 0.
function resolve(    p, node, i, xs, ys, zs, size, a, b, c, k, o) {
    npages = 0
    walk(0)
    for (p = 1; p <= npages; p++) {
        node = page[p]
        for (i = 1; i <= nops[node]; i++) {
            xs = opx[node, i]; ys = opy[node, i]; zs = opz[node, i]
            size = length(xs) * length(ys) * length(zs)
            for (a = 1; a <= length(xs); a++)
                for (b = 1; b <= length(ys); b++)
                    for (c = 1; c <= length(zs); c++) {
                        k = opcode_of(node, i, a, b, c)
                        if (!(k in best_size) || size < best_size[k]) {
                            best_size[k] = size
                            best_node[k] = node
                        } else if (size == best_size[k] && best_node[k] != node) {
                            tie_key[++ntie] = k
                            tie_size[ntie] = size
                            tie_node[ntie] = node
                        }
                    }
        }
    }
    for (o = 1; o <= nopc; o++) {
        k = op_key[o]
        if (!(k in best_node) && (op_pre[o] in FALLBACK))
            k = FALLBACK[op_pre[o]] SUBSEP op_xyz[o]
        chosen[o] = (k in best_node) ? best_node[k] : 0
    }
}

function walk(node,    i, c) {
    for (i = 1; i <= nkids[node]; i++) {
        c = kid[node, i]
        path[c] = (node == 0) ? name[c] : (path[node] "/" name[c])
        if (nops[c])
            page[++npages] = c
        walk(c)
    }
}

# Report documented opcodes no page covers, keys that cover none, and
# ties. Returns 1 if coverage was counted, into ncovered.
function check_ops(    p, node, i, o, nmiss, t, k, first, second, seen) {
    if (!load_opcodes()) {
        warn("opcodes", "cannot list the opcodes (" oplist_problem "); coverage not checked")
        return 0
    }
    resolve()
    if (npages == 0)
        return 0
    for (p = 1; p <= npages; p++) {
        node = page[p]
        for (i = 1; i <= nops[node]; i++)
            if (!covers_known(node, i))
                warn(where_of[node], "opcode key " repr(optext[node, i]) \
                    " matches no documented opcode")
    }
    nmiss = 0
    for (o = 1; o <= nopc; o++)
        if (!chosen[o] && ++nmiss <= 40)
            warn("opcodes", "no page explains " op_text[o] " " op_mn[o])
    if (nmiss > 40)
        warn("opcodes", "... and " (nmiss - 40) " more opcodes with no page (-v opmap=1 lists them)")
    for (t = 1; t <= ntie; t++) {
        k = tie_key[t]
        first = path[best_node[k]]
        second = path[tie_node[t]]
        if ((k in known) && best_size[k] == tie_size[t] && !((first SUBSEP second) in seen)) {
            seen[first SUBSEP second] = 1
            warn("opcodes", first " and " second " tie on " key_text(k) "; " first " wins")
        }
    }
    ncovered = nopc - nmiss
    return 1
}

function covers_known(node, i,    a, b, c) {
    for (a = 1; a <= length(opx[node, i]); a++)
        for (b = 1; b <= length(opy[node, i]); b++)
            for (c = 1; c <= length(opz[node, i]); c++)
                if (opcode_of(node, i, a, b, c) in known)
                    return 1
    return 0
}

# One opcode that key i of a node covers, taking the a'th, b'th and c'th
# digits of its sets, as the lookup key prefix SUBSEP x SUBSEP y SUBSEP z.
function opcode_of(node, i, a, b, c) {
    return oppre[node, i] SUBSEP substr(opx[node, i], a, 1) \
        SUBSEP substr(opy[node, i], b, 1) SUBSEP substr(opz[node, i], c, 1)
}

function key_text(k,    f) {
    split(k, f, SUBSEP)
    return f[1] f[2] f[3] f[4]
}

# ---- Writing the outline ----

function write_header(    i, from) {
    put("; z80mc HELP outline, made by tools/src/hlp/md2hlp.awk")
    from = ""
    for (i = 1; i <= nfiles; i++)
        from = from (i > 1 ? ", " : "") basename(files[i])
    put("; from " from ". Edit those, not this.")
}

function emit(node, depth,    i, s, keys, nk) {
    hixoff[hixn] = outbytes; hixind[hixn] = depth; hixcnt[hixn] = npanel[node]; hixn++
    put(spaces(depth) "*" name[node])
    if (nops[node] || adrkeys[node] != "") {
        s = ";@"
        for (i = 1; i <= nops[node]; i++)
            s = s " " oppre[node, i] norm_digit(opx[node, i]) \
                norm_digit(opy[node, i]) norm_digit(opz[node, i])
        put(s adrkeys[node])
        # The index: each key, the domain's file, and this heading's
        # number there, counting every heading from 0 in file order.
        if (IDX != "") {
            nk = split(substr(s adrkeys[node], 4), keys, " ")
            for (i = 1; i <= nk; i++)
                printf "%s %s %d\r\n", keys[i], idxdom, idxn > IDX
        }
    }
    idxn++
    for (i = 1; i <= npanel[node]; i++)
        put(pl[node, i])
    for (i = 1; i <= nkids[node]; i++)
        emit(kid[node, i], depth + 1)
}

# A digit as the outline carries it: '.', one digit, or an explicit set.
function norm_digit(d) {
    if (length(d) == 8)
        return "."
    if (length(d) == 1)
        return d
    return "[" d "]"
}

function put(line) {
    outbytes += length(line) + 2
    if (OUT == "")
        printf "%s\r\n", line
    else
        printf "%s\r\n", line > OUT
}

# NAME.HIX, beside NAME.HLP: the index the panel would otherwise build by
# reading the whole file. 'H' 'X', version 1, the .HLP's size (3 bytes,
# low first), the number of headings, then 5 bytes a heading in file
# order: where its line starts (3 bytes, low first), its indent, and how
# many text lines it has. awk cannot be trusted to write a zero byte, so
# the bytes go through the shell's printf as octal.
function write_hix(path,    i, s) {
    s = "\\110\\130\\001" oct3(outbytes) sprintf("\\%03o", hixn)
    for (i = 0; i < hixn; i++)
        s = s oct3(hixoff[i]) sprintf("\\%03o\\%03o", hixind[i], hixcnt[i])
    if (system("printf '" s "' > " shell_quote(path)) != 0)
        exit 1
}

# A number as three bytes, low first, each as a \ooo escape.
function oct3(n) {
    return sprintf("\\%03o\\%03o\\%03o", n % 256, int(n / 256) % 256, int(n / 65536) % 256)
}

function file_name(node,    s) {
    s = toupper(name[node])
    gsub("[^" UPPER "0123456789]", "", s)
    s = substr(s, 1, 8)
    return (s == "" ? "HELP" : s) ".HLP"
}

function count_tree(node,    i, j, c) {
    for (i = 1; i <= nkids[node]; i++) {
        c = kid[node, i]
        lvcount[level[c]]++
        nlines += npanel[c]
        for (j = 1; j <= npanel[c]; j++) {
            if (length(pl[c, j]) > LINE_FIT) {
                nwide++
                nslides += int((length(pl[c, j]) - 1) / LINE_FIT)
            }
            if (length(pl[c, j]) > longest)
                longest = length(pl[c, j])
        }
        count_tree(c)
    }
}

# ---- Strings ----

function strip(s) {
    sub("^" WS "+", "", s)
    sub(WS "+$", "", s)
    return s
}

# The length of s in characters, as Python counts it.
function chars(s,    n, i) {
    if (!BYTES)
        return length(s)
    n = 0
    for (i = 1; i <= length(s); i++)
        if (!(substr(s, i, 1) in UTF8_CONT))
            n++
    return n
}

# Every character from space to '~'.
function printable(s,    i, c) {
    for (i = 1; i <= length(s); i++) {
        c = substr(s, i, 1)
        if (!(c in ORD) || ORD[c] < 32 || ORD[c] > 126)
            return 0
    }
    return 1
}

# A string quoted as Python's repr() quotes it, for the messages.
function repr(s,    q, out, i, c) {
    q = (index(s, "'") && !index(s, "\"")) ? "\"" : "'"
    out = q
    for (i = 1; i <= length(s); i++) {
        c = substr(s, i, 1)
        if (c == q || c == "\\")
            out = out "\\" c
        else if (c == "\t")
            out = out "\\t"
        else if (c == "\r")
            out = out "\\r"
        else if ((c in ORD) && (ORD[c] < 32 || ORD[c] == 127))
            out = out sprintf("\\x%02x", ORD[c])
        else
            out = out c
    }
    return out q
}

function spaces(n,    s) {
    s = ""
    while (n-- > 0)
        s = s " "
    return s
}

function basename(p) {
    sub(/.*\//, "", p)
    return p
}

function shell_quote(s,    parts, n, i, out) {
    n = split(s, parts, "'")
    out = "'" parts[1]
    for (i = 2; i <= n; i++)
        out = out "'\\''" parts[i]
    return out "'"
}
