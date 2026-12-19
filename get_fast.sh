#!/bin/sh
# Fast parallel range downloader for Poly Strike i386.
# Usage: sh get_fast.sh   (optional: PARTS=32 sh get_fast.sh)
URL="${URL:-https://raw.githubusercontent.com/kirilltitov777z-dotcom/poly_strike_godot/main/polystrike_godot}"
OUT="${OUT:-polystrike_godot}"
TOTAL=40956940
CHUNK=262144
PARTS="${PARTS:-24}"
DIR=".ps_parts"

if command -v curl >/dev/null 2>&1; then
  DL=curl
elif command -v wget >/dev/null 2>&1; then
  DL=wget
else
  echo "Need curl or wget" >&2
  exit 1
fi

# GNU wget has --no-check-certificate, BusyBox wget does not.
WGET_TLS=""
if [ "$DL" = wget ] && wget --help 2>&1 | grep -q -- '--no-check-certificate'; then
  WGET_TLS="--no-check-certificate"
fi

# BusyBox wget rejects HTTP 206 Partial Content, so probe Range support
# with a 64-byte request. If it fails, fall back to a single stream.
if [ "$DL" = wget ]; then
  probe=".ps_probe_$$"
  rm -f "$probe"
  wget -q $WGET_TLS -T 20 --header="Range: bytes=0-63" --header="Accept-Encoding: identity" -O "$probe" "$URL" >/dev/null 2>&1
  psz=0
  [ -f "$probe" ] && psz=$(wc -c < "$probe" | tr -d ' ')
  rm -f "$probe"
  [ "$psz" -eq 64 ] || DL=wget1
fi

N=$(( (TOTAL + CHUNK - 1) / CHUNK ))
mkdir -p "$DIR" || exit 1

part_want() {
  i=$1
  s=$(( i * CHUNK ))
  e=$(( s + CHUNK - 1 ))
  [ "$e" -ge "$TOTAL" ] && e=$(( TOTAL - 1 ))
  echo $(( e - s + 1 ))
}

part_name() {
  printf '%s/%06d.part' "$DIR" "$1"
}

fsize() {
  if [ -f "$1" ]; then
    wc -c < "$1" | tr -d ' '
  else
    echo 0
  fi
}

fetch() {
  i=$1
  s=$(( i * CHUNK ))
  e=$(( s + CHUNK - 1 ))
  [ "$e" -ge "$TOTAL" ] && e=$(( TOTAL - 1 ))
  want=$(part_want "$i")
  f=$(part_name "$i")
  sz=$(fsize "$f")
  [ "$sz" -eq "$want" ] && return 0
  t=1
  while [ "$t" -le 8 ]; do
    rm -f "$f"
    if [ "$DL" = curl ]; then
      curl -fsSL --connect-timeout 15 --max-time 90 \
        -r "$s-$e" -H "Accept-Encoding: identity" -o "$f" "$URL" >/dev/null 2>&1
    else
      wget -q $WGET_TLS -T 30 --header="Range: bytes=$s-$e" \
        --header="Accept-Encoding: identity" -O "$f" "$URL" >/dev/null 2>&1
    fi
    sz=$(fsize "$f")
    [ "$sz" -eq "$want" ] && return 0
    t=$(( t + 1 ))
    sleep 1
  done
  echo "chunk $i failed" >&2
  return 1
}

if [ "$DL" = wget1 ]; then
  echo "curl not found and wget cannot do byte ranges; single-stream download (~8-13 min)"
  n=1
  while [ "$n" -le 5 ]; do
    rm -f "$OUT.tmp"
    wget -q $WGET_TLS -O "$OUT.tmp" "$URL" >/dev/null 2>&1
    sz=$(fsize "$OUT.tmp")
    if [ "$sz" -eq "$TOTAL" ]; then
      mv -f "$OUT.tmp" "$OUT"
      chmod +x "$OUT"
      rm -rf "$DIR"
      echo "OK: $OUT ($sz bytes) is ready. Run: ./$OUT"
      exit 0
    fi
    echo "  retry $n/5..." >&2
    n=$(( n + 1 ))
    sleep 2
  done
  echo "download failed (got $sz bytes, want $TOTAL)" >&2
  rm -f "$OUT.tmp"
  exit 1
fi

echo "poly_strike: $N chunks x ${CHUNK}B, $PARTS parallel workers ($DL)"
i=0
while [ "$i" -lt "$N" ]; do
  b=0
  while [ "$i" -lt "$N" ] && [ "$b" -lt "$PARTS" ]; do
    fetch "$i" &
    i=$(( i + 1 ))
    b=$(( b + 1 ))
  done
  wait
  echo "  chunks $i/$N"
done

rm -f "$OUT.tmp"
i=0
bad=0
while [ "$i" -lt "$N" ]; do
  want=$(part_want "$i")
  f=$(part_name "$i")
  sz=$(fsize "$f")
  if [ "$sz" -ne "$want" ]; then
    echo "bad chunk $i ($sz/$want), rerun the script to retry only missing chunks" >&2
    bad=1
    break
  fi
  cat "$f" >> "$OUT.tmp" || { bad=1; break; }
  i=$(( i + 1 ))
done

if [ "$bad" -ne 0 ]; then
  rm -f "$OUT.tmp"
  exit 1
fi

sz=$(fsize "$OUT.tmp")
if [ "$sz" -ne "$TOTAL" ]; then
  echo "bad total size $sz (want $TOTAL)" >&2
  rm -f "$OUT.tmp"
  exit 1
fi

mv -f "$OUT.tmp" "$OUT"
chmod +x "$OUT"
rm -rf "$DIR"
echo "OK: $OUT ($sz bytes) is ready. Run: ./$OUT"
