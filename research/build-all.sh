export DEBIAN_FRONTEND=noninteractive; for i in 1 2 3 4 5 6; do apt-get update -qq -o APT::Update::Error-Mode=any 2>/dev/null && break; sleep 20; done
echo "## availability"; for f in desktop-minimal-amd64 desktop-amd64 desktop-minimal-recommends-amd64 desktop-recommends-amd64; do miss=; n=0; for p in $(sed 's/ .*//' /src/zorin-os-lite-meta-1.6.4/$f); do n=$((n+1)); c=$(apt-cache policy $p 2>/dev/null | awk '/Candidate:/{print $2}'); { [ -z "$c" ] || [ "$c" = "(none)" ]; } && miss="$miss $p"; done; echo "$f: $n packages, not in 26.04:$miss"; done
apt-get install -y -qq devscripts equivs build-essential fakeroot >/dev/null 2>&1
for d in /src/zorin-* /src/xfce4-zorin*; do n=$(basename $d); case $n in zorin-os-lite-meta*|zorin-os-overlay*|zorin-os-default-settings*) continue;; esac
 rm -rf /b/$n; mkdir -p /b; cp -r $d /b/$n; cd /b/$n
 ( mk-build-deps -i -r -t 'apt-get -y -qq --no-install-recommends' debian/control && dpkg-buildpackage -us -uc -b -d ) >/out/$n.log 2>&1 && echo "OK   $n" || echo "FAIL $n: $(grep -i -E 'error|unmet|not found|Depends:' /out/$n.log | head -3 | cut -c1-220 | tr '\n' '|')"
done; mv /b/*.deb /out/ 2>/dev/null; rm -f /out/*build-deps*; ls /out/*.deb | wc -l
