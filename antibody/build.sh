# in a container: /w = antibody/, /p = the project (read only, for the files that the intents name in Fix=), /out
set -e; apt-get update -qq 2>/dev/null; apt-get install -y -qq equivs gettext >/dev/null 2>&1
mkdir /b; cp -r /w/. /b; cd /b
# translations of the application: every text of the code must be in each .po, then compiled
xgettext -L Python -kN_ --from-code=UTF-8 -o /tmp/antibodies.pot antibodies report-problem gesture-settings
for po in po/*.po; do l=$(basename $po .po)
  missing=$(msgcmp $po /tmp/antibodies.pot 2>&1) || { echo "$po is not complete: $missing"; exit 1; }
  mkdir -p locale/$l/LC_MESSAGES; msgfmt -c -o locale/$l/LC_MESSAGES/antibodies.mo $po
  grep -q " locale/$l/LC_MESSAGES/antibodies.mo " antibodies.equivs || { echo "not packaged: $po"; exit 1; }
done
for f in intents/*.intent; do grep -q " $f " antibodies.equivs || { echo "not packaged: $f"; exit 1; }; done
# the patches and scripts of the antibodies, shown by the application, under /usr/share/antibody/fixes/<path in the project>
for fix in $(sed -n 's/^Fix=//p' intents/*.intent | tr ';' '\n' | sort -u); do
  [ -f "/p/$fix" ] || { echo "Fix= names a file that is not in the project: $fix"; exit 1; }
  mkdir -p "fixes/$(dirname "$fix")"
  # a patch is shown and copied from here: it says who wrote it and its license on top (patches/COPYRIGHT)
  if [[ $fix == patches/*.patch ]] && ! head -20 "/p/$fix" | grep -q '^Author:'; then
    { bash /p/research/patch-header.sh /p/patches/COPYRIGHT "$fix"; cat "/p/$fix"; } > "fixes/$fix"
  else cp "/p/$fix" "fixes/$fix"; fi
  printf ' fixes/%s /usr/share/antibody/fixes/%s/\n' "$fix" "$(dirname "$fix")" >> /tmp/files
done
mkdir -p fixes/patches; cp /p/patches/COPYRIGHT fixes/patches/COPYRIGHT
printf ' fixes/patches/COPYRIGHT /usr/share/antibody/fixes/patches/\n' >> /tmp/files
# equivs takes the Files: lines in a block, so the new lines go right after the last one
awk 'FNR==NR{extra=extra $0 "\n"; next} /^Files:/{f=1} f && !/^ /&&!/^Files:/{printf "%s", extra; f=0} {print}' /tmp/files antibodies.equivs > /tmp/eq && mv /tmp/eq antibodies.equivs
 equivs-build antibodies.equivs >/out/antibodies.log 2>&1 || { tail /out/antibodies.log; exit 1; }
cp antibodies_*.deb /out; chown $(stat -c %u:%g /out) /out/antibodies_*; ls antibodies_*.deb
