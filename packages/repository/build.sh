# in a container: /w = packages/repository, /out; URL = the address of the stable repository that users read
# (PUBLIC_URL of research/ci/ci.conf). Builds tract-repository and the transitional antibody-repository.
set -e; [ -n "$URL" ] || { echo "URL is not set"; exit 1; }
apt-get update -qq 2>/dev/null; apt-get install -y -qq equivs >/dev/null 2>&1
mkdir /b; cp -r /w/. /b; cd /b; sed "s#@URL@#$URL#" tract.sources.in > tract.sources
for p in tract-repository antibody-repository; do
	equivs-build $p.equivs >/out/$p.log 2>&1 || { tail /out/$p.log; exit 1; }
done
cp tract-repository_*.deb antibody-repository_*.deb /out; chown $(stat -c %u:%g /out) /out/*-repository_*; ls *-repository_*.deb
