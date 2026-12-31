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
| Daily work | jq, yq, shellcheck |
| Emulation | qemu-system-x86_64, qemu-img, qemu-user for other architectures |

Without `/dev/kvm` QEMU uses software emulation, which is much slower than a real virtual machine.
It is not a security boundary: do not run untrusted code in it next to secrets.

Versions are in the [Dockerfile](Dockerfile) and [requirements.txt](requirements.txt), pinned by
digest where the source is an image.

## Build and publish

A push to `develop` builds the image, checks that every tool starts and publishes it. A weekly run
rebuilds it to pick up Debian security updates.

```sh
docker build -t hermes-tools:local .
```

## Updates

Renovate proposes new versions two weeks after their release. Patch, minor and digest updates merge
when the build passes. This needs a `RENOVATE_TOKEN` secret, because pull requests made with the
default workflow token start no build.

This repository is public: keep it free of internal names, hosts and secrets.
