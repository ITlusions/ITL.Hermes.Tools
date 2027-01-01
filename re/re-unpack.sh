#!/bin/sh
# Unpacks the downloads in /files to /out. Every file gets the same date, so an unchanged version gives
# an unchanged image layer and a rebuild does not store it in the registry again.
set -eu

mkdir -p /out/bin /out/tools

unzip -q /files/ghidra.zip -d /tmp/ghidra
mv /tmp/ghidra/ghidra_* /out/ghidra
# The agents have no desktop, run no Ghidra server and use Linux x86-64: leave out what belongs to the rest.
rm -rf /out/ghidra/docs /out/ghidra/server /out/ghidra/Ghidra/Features/GhidraServer/data/yajsw-*
find /out/ghidra -name '*-src.zip' -delete
find /out/ghidra -type d -path '*/os/*' \( -name 'win_*' -o -name 'mac_*' -o -name 'linux_arm_64' \) -prune -exec rm -rf {} +
ln -s /opt/ghidra/support/analyzeHeadless /out/bin/analyzeHeadless

unzip -q /files/jadx.zip -d /out/tools/jadx
rm -f /out/tools/jadx/bin/*.bat /out/tools/jadx/bin/jadx-gui
chmod 755 /out/tools/jadx/bin/jadx
ln -s /opt/re-tools/jadx/bin/jadx /out/bin/jadx

install -m 644 /files/apktool.jar /files/gef.py /out/tools/
printf '#!/bin/sh\nexec java -jar /opt/re-tools/apktool.jar "$@"\n' > /out/bin/apktool
printf '#!/bin/sh\nexec gdb-multiarch -q -x /opt/re-tools/gef.py "$@"\n' > /out/bin/gef
# Python with pwntools, lief, pefile, r2pipe and pyghidra.
printf '#!/bin/sh\nexec /opt/re/bin/python "$@"\n' > /out/bin/re-python

unzip -q /files/capa.zip capa -d /out/tools/capa
chmod 755 /out/tools/capa/capa
# capa unpacks itself before it runs. A Hermes sandbox mounts /tmp noexec, so it uses the home folder.
printf '#!/bin/sh\nTMPDIR="$HOME" exec /opt/re-tools/capa/capa "$@"\n' > /out/bin/capa
unzip -q /files/goresym.zip GoReSym -d /out/bin
chmod 755 /out/bin/apktool /out/bin/gef /out/bin/re-python /out/bin/capa /out/bin/GoReSym

find /out -exec touch -h -d '2020-01-01 00:00:00 UTC' {} +
