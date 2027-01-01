# Reverse engineering tools for a Hermes sandbox: the image a profile runs its terminal commands in.
# It holds no Hermes Agent. Every download is pinned; Renovate keeps the versions current.

# Reverse engineering tools without a usable Debian package. Each download is checked against its SHA-256.
FROM debian:trixie-20261020-slim@sha256:62bd423aeee912639ca8ee681c2b762cb3e25137e0a92b20be455898a9f034ad AS re-files
RUN apt-get update && apt-get install -y --no-install-recommends unzip && rm -rf /var/lib/apt/lists/*

# renovate: depName=radareorg/radare2
ARG RADARE2_VERSION=6.2.6
ARG RADARE2_SHA256=0dddf90e217e38a6a658881b9ec7e217198487c75b7f82a332b3cbd30834636f
ADD --checksum=sha256:${RADARE2_SHA256} https://github.com/radareorg/radare2/releases/download/${RADARE2_VERSION}/radare2_${RADARE2_VERSION}_amd64.deb /files/radare2.deb

# renovate: depName=skylot/jadx
ARG JADX_VERSION=v1.5.7
ARG JADX_SHA256=1755e4242ade71a077438723689f404079592ec7764a3a0572f98fef94ebcbf3
ADD --checksum=sha256:${JADX_SHA256} https://github.com/skylot/jadx/releases/download/${JADX_VERSION}/jadx-${JADX_VERSION#v}.zip /files/jadx.zip

# renovate: depName=iBotPeaches/Apktool
ARG APKTOOL_VERSION=v3.0.3
ARG APKTOOL_SHA256=dbf930b076c6b9be08d57c449cacefc3bdd6b71ebd59b3066fc0e1f5b14f9423
ADD --checksum=sha256:${APKTOOL_SHA256} https://github.com/iBotPeaches/Apktool/releases/download/${APKTOOL_VERSION}/apktool_${APKTOOL_VERSION#v}.jar /files/apktool.jar

# renovate: depName=mandiant/capa
ARG CAPA_VERSION=v10.0.0
ARG CAPA_SHA256=a925f10191a26046093ac943949f73df14cf47aff3bc1e257a8a022372f6e282
ADD --checksum=sha256:${CAPA_SHA256} https://github.com/mandiant/capa/releases/download/${CAPA_VERSION}/capa-${CAPA_VERSION}-linux-py313.zip /files/capa.zip

# renovate: depName=mandiant/GoReSym
ARG GORESYM_VERSION=v3.4.1
ARG GORESYM_SHA256=a557124857f95a589f8ce3525119c2d18c7c7fc7c4225c92ff94e3effb38748d
ADD --checksum=sha256:${GORESYM_SHA256} https://github.com/mandiant/GoReSym/releases/download/${GORESYM_VERSION}/GoReSym-linux.zip /files/goresym.zip

# Update the version, date and checksum by hand: the build date is part of the file name.
# renovate-by-hand: depName=NationalSecurityAgency/ghidra extractVersion=^Ghidra_(?<version>.+)_build$
ARG GHIDRA_VERSION=12.2
ARG GHIDRA_DATE=20261016
ARG GHIDRA_SHA256=2c2cd776db3c1f6a097ba418922378ac3649cadd5e844a6f5f088ae628a7be67
ADD --checksum=sha256:${GHIDRA_SHA256} https://github.com/NationalSecurityAgency/ghidra/releases/download/Ghidra_${GHIDRA_VERSION}_build/ghidra_${GHIDRA_VERSION}_PUBLIC_${GHIDRA_DATE}.zip /files/ghidra.zip

# renovate-by-hand: depName=hugsy/gef extractVersion=^(?<version>.+)$
ARG GEF_VERSION=2026.01
ARG GEF_SHA256=04cdfe961f1e9151933d32cf6b548d9e6a76a1aef8b27c020c575b8d4264ed20
ADD --checksum=sha256:${GEF_SHA256} https://raw.githubusercontent.com/hugsy/gef/${GEF_VERSION}/gef.py /files/gef.py

COPY re-unpack.sh /re-unpack.sh
RUN sh /re-unpack.sh

FROM debian:trixie-20261020-slim@sha256:62bd423aeee912639ca8ee681c2b762cb3e25137e0a92b20be455898a9f034ad

# The JDK is for Ghidra, jadx and apktool.
RUN --mount=type=bind,from=re-files,source=/files,target=/mnt/re-files \
    apt-get update \
    && apt-get install -y --no-install-recommends ca-certificates openjdk-25-jdk-headless \
        python3 python3-venv python3-dev gcc g++ libc6-dev binutils file xxd unzip \
        gdb gdb-multiarch gdbserver strace ltrace \
        binwalk yara upx-ucl checksec patchelf ssdeep \
        squashfs-tools 7zip cabextract cpio innoextract msitools device-tree-compiler \
        libimage-exiftool-perl osslsigncode wabt \
        /mnt/re-files/radare2.deb \
    && rm -rf /var/lib/apt/lists/*

COPY --from=re-files /out/ghidra /opt/ghidra
COPY --from=re-files /out/tools /opt/re-tools
COPY --from=re-files /out/bin /usr/local/bin
ENV GHIDRA_INSTALL_DIR=/opt/ghidra

COPY requirements.txt /tmp/requirements.txt
RUN python3 -m venv /opt/re \
    && /opt/re/bin/pip install --no-cache-dir -r /tmp/requirements.txt \
    && for tool in floss frida frida-ps frida-trace ROPgadget vol pwn olevba oleid rtfobj; do \
        ln -s "/opt/re/bin/$tool" "/usr/local/bin/$tool" || exit 1; done \
    && rm /tmp/requirements.txt
