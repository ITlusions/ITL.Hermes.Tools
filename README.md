# ITL.Hermes.Tools

Container image with [Hermes Agent](https://github.com/NousResearch/hermes-agent) and the tools agents
use for development and security work.

```
git.itlusions.com/itlusions/hermes-tools:<hermes version>
```

## Contents

| Area | Tools |
|---|---|
| Security | trivy, grype, syft, gitleaks, semgrep |
| Kubernetes | kubectl, helm, kubeconform, kubescape |
| Supply chain | crane, cosign |
| Daily work | gh, jq, yq, shellcheck |
| Development | uv, ruff, poetry, hadolint, actionlint, gdb, strace, ltrace, git-lfs |
| Files and network | wget, zip, rsync, fd, tree, htop, lsof, dig, nc, socat |
| Database clients | psql, redis-cli |
| Building C and C++ | gcc, g++, clang, lld, make, cmake, ninja, meson, autotools, nasm, bison, flex, headers for OpenSSL, zlib, libffi and libelf |
| Emulation | qemu-system-x86_64, qemu-img, qemu-user for other architectures |
| Desktop | A virtual Xfce screen per profile (TigerVNC) and cua-driver, for computer use |

Start a screen with `hermes computer-use screen start`, or set `bot_desktop.auto_start: true`. Hermes wants
at least 1536 MB of free memory before it starts one.

Without `/dev/kvm` QEMU uses software emulation, which is much slower than a real virtual machine.
It is not a security boundary: do not run untrusted code in it next to secrets.

Versions are in the [Dockerfile](Dockerfile) and the two requirements files, pinned by
digest where the source is an image.

## Reverse engineering image

A second, separate image holds the reverse engineering tools. It contains no Hermes Agent: a profile runs
its terminal commands in it, and Hermes itself stays in its own image.

```
git.itlusions.com/itlusions/hermes-tools-re:ghidra-<Ghidra version>
```

| Area | Tools |
|---|---|
| Decompilers | Ghidra (`analyzeHeadless`, or `pyghidra` in `re-python`), radare2, jadx, apktool |
| Binaries | binwalk, yara, capa, floss, GoReSym, checksec, patchelf, upx, ssdeep, exiftool, osslsigncode, wabt |
| Debugging | gdb with GEF (`gef`), gdb-multiarch, gdbserver, strace, ltrace, frida, pwntools, ROPgadget |
| Documents and memory dumps | olevba, oleid, rtfobj, volatility3 (`vol`) |
| Unpacking | 7z, cabextract, innoextract, msitools, squashfs-tools, cpio, dtc |

Give a profile this image with the `docker` terminal backend, which needs a Docker daemon:

```sh
hermes -p <profile> config set terminal.backend docker
hermes -p <profile> config set terminal.docker_image git.itlusions.com/itlusions/hermes-tools-re:<tag>
```

Ghidra and GEF need a hand at an update: Renovate opens the pull request, and someone adds the new checksum
(and for Ghidra the build date) from the release page.

A sandbox is not a virtual machine. Look at malware with static tools only, and run a sample only in a
separate, disposable virtual machine without network access or credentials.

## Build and publish

A push to `develop` builds the image, checks that every tool starts and publishes it. A weekly run
rebuilds it to pick up Debian security updates.

```sh
docker build -t hermes-tools:local .
docker build -t hermes-tools-re:local re
```

## Updates

Renovate proposes new versions two weeks after their release. Patch, minor and digest updates merge
when the build passes. This needs a `RENOVATE_TOKEN` secret, because pull requests made with the
default workflow token start no build.

This repository is public: keep it free of internal names, hosts and secrets.
