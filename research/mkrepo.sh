# renew the local repository: new files replace older versions of the same package
set -e; for f; do [ -f "$f" ] || { echo "no file: $f"; exit 1; }; done; fs=$(realpath "$@"); cd "$(dirname "$0")/../repo"; for f in $fs; do n=$(basename "$f"); rm -f "${n%%_*}"_*.deb; cp "$f" .; done
docker run --init --rm --user "$(id -u):$(id -g)" -v "$PWD":/r antibody-ci bash -c 'cd /r; dpkg-scanpackages -m . 2>/dev/null > Packages'; grep -c ^Package: Packages
