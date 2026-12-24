#!/bin/bash
# patch-header.sh COPYRIGHT patches/PKG/NAME.patch: the Author: and License: lines of a patch, from the Files: stanzas
# and the table of licenses of patches/COPYRIGHT
awk -v f="${2#*patches/}" -v pkg="$(echo "${2#*patches/}" | cut -d/ -f1)" '
  /^Files:/ { files = $0; sub(/^Files: */, "", files); inf = 1; inc = 0; next }
  inf && /^       [^ ]/ { x = $0; gsub(/^ +/, "", x); files = files " " x; next }
  /^Copyright:/ { c = $0; sub(/^Copyright: */, "", c); sub(/^[0-9-]+ /, "", c); inf = 0; inc = 1
                  n = split(files, a, " "); for (i = 1; i <= n; i++) who[a[i]] = c; next }
  inc && /^           [^ ]/ { x = $0; gsub(/^ +/, "", x); sub(/^[0-9-]+ /, "", x)
                  n = split(files, a, " "); for (i = 1; i <= n; i++) who[a[i]] = who[a[i]] "; " x; next }
  { inf = 0; inc = 0 }
  /^Package / { tab = 1; next }
  tab && NF { k = $1; $1 = ""; sub(/^ +/, ""); lic[k] = $0 }
  END { if (!(pkg in lic)) { print "no license for " pkg > "/dev/stderr"; exit 1 }
        print "Author: " ((f in who) ? who[f] : who["*"]); print "License: " lic[pkg] ", that of " pkg }' "$1"
