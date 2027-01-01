# Hermes Agent with the tools the agents use for development and security work.
# Every version is pinned by tag and digest; Renovate keeps them current.

FROM aquasec/trivy:0.77.0@sha256:6c905f47039ccead7e05e9c452b9a880e02d5a410d7eb6b70fa71fd9f7f54a36 AS trivy
FROM anchore/grype:v0.124.0@sha256:4a04a5aa499cf7b31034a7a64adc098d642ab35b76535db878503dfacf8e9a77 AS grype
FROM anchore/syft:v1.58.0@sha256:1be4f32a53fdf0e20751603b88a26853044648089a017cc5cad7f5778a9fda03 AS syft
FROM zricethezav/gitleaks:v8.30.1@sha256:c00b6bd0aeb3071cbcb79009cb16a60dd9e0a7c60e2be9ab65d25e6bc8abbb7f AS gitleaks
FROM registry.k8s.io/kubectl:v1.37.4@sha256:ffa73f706fa1bd37dee6b5300670334b0275a8754ac263f7623b1ff51e219c21 AS kubectl
FROM alpine/helm:4.3.3@sha256:7a67b35df96f2ebc295072d4748a82853224c8ea70eed5aaddc107482d0589ba AS helm
FROM ghcr.io/yannh/kubeconform:v0.8.0@sha256:faffaf43f95aa6425306e1ab8d6fcad72acb9049158f38e574c085ea1ec0f64e AS kubeconform
FROM quay.io/kubescape/kubescape-cli:v4.0.23@sha256:48bf3e3c7e85062550ee15ef07b15f5bc21f4226f3811a64bca4e42f3dd15870 AS kubescape
FROM gcr.io/go-containerregistry/crane:v0.22.1@sha256:1f968817b95790bed063f71175aa6b8ff879fa17064020415f3e18bb6e6a36e1 AS crane
FROM ghcr.io/sigstore/cosign/cosign:v3.1.6@sha256:7d08ec40d6f6fd9ced81a498c367ee6d4dd90d73218f58a791f78661bdbef769 AS cosign
FROM mikefarah/yq:4.55.1@sha256:fa87b3ad7c976c0bed64906caf15d7038da29b47d70259a613aa7694de6dc71b AS yq
FROM hadolint/hadolint:v2.16.1@sha256:e34c5043282e5d76212d5aff8e0cf002fb9348d6ccf19bd487b4a4675a16ff6d AS hadolint
FROM rhysd/actionlint:1.7.12@sha256:b1934ee5f1c509618f2508e6eb47ee0d3520686341fec936f3b79331f9315667 AS actionlint

FROM docker.io/nousresearch/hermes-agent:v1.1.2@sha256:9f8dd7b15c93167a77a9fc0b72eca822d1ff35c322f5cdd0381c3bb18ca3d312

COPY --from=trivy /usr/local/bin/trivy /usr/local/bin/trivy
COPY --from=grype /grype /usr/local/bin/grype
COPY --from=syft /syft /usr/local/bin/syft
COPY --from=gitleaks /usr/bin/gitleaks /usr/local/bin/gitleaks
COPY --from=kubectl /bin/kubectl /usr/local/bin/kubectl
COPY --from=helm /usr/bin/helm /usr/local/bin/helm
COPY --from=kubeconform /kubeconform /usr/local/bin/kubeconform
COPY --from=kubescape /usr/bin/kubescape /usr/local/bin/kubescape
COPY --from=crane /ko-app/crane /usr/local/bin/crane
COPY --from=cosign /ko-app/cosign /usr/local/bin/cosign
COPY --from=yq /usr/bin/yq /usr/local/bin/yq
COPY --from=hadolint /bin/hadolint /usr/local/bin/hadolint
COPY --from=actionlint /usr/local/bin/actionlint /usr/local/bin/actionlint

# GitHub CLI from its release, checked against the SHA-256.
# renovate: depName=cli/cli
ARG GH_VERSION=v2.108.0
ARG GH_SHA256=09e70fd99387e52be0194131aafbac111d3404970ccc0a936f77654bba5f691e
ADD --checksum=sha256:${GH_SHA256} https://github.com/cli/cli/releases/download/${GH_VERSION}/gh_${GH_VERSION#v}_linux_amd64.tar.gz /tmp/gh.tar.gz
RUN tar -xzf /tmp/gh.tar.gz -C /usr/local/bin --strip-components=2 --no-same-owner --wildcards '*/bin/gh' \
    && rm /tmp/gh.tar.gz
# git uses the gh sign-in for github.com. The empty entry drops helpers configured before it.
RUN git config --system --add credential.https://github.com.helper '' \
    && git config --system --add credential.https://github.com.helper '!/usr/local/bin/gh auth git-credential'

# The base image runs as root and drops privileges itself, so no USER change is needed.
# qemu runs in software emulation (TCG) unless the container gets /dev/kvm.
RUN apt-get update \
    && apt-get install -y --no-install-recommends jq shellcheck python3-venv \
        qemu-system-x86 qemu-user qemu-utils \
        git-lfs gdb strace ltrace file xxd patch vim-tiny nano \
        wget zip unzip rsync fd-find tree htop lsof \
        bind9-dnsutils netcat-openbsd socat postgresql-client redis-tools \
        build-essential autoconf automake libtool ninja-build meson clang lld nasm bison flex \
        gawk bc libssl-dev zlib1g-dev libffi-dev libelf-dev \
    && ln -s /usr/bin/fdfind /usr/local/bin/fd \
    && rm -rf /var/lib/apt/lists/*

# Bot Desktop: a virtual Xfce screen per profile (`hermes computer-use screen`). The package list is the one
# Hermes checks for, plus at-spi2-core so computer_use can read on-screen elements. The pod runs unprivileged,
# so none of this can be installed at runtime.
RUN apt-get update \
    && apt-get install -y --no-install-recommends tigervnc-standalone-server xfce4-panel xfwm4 xfdesktop4 \
        xfce4-settings xfce4-terminal dbus-x11 x11-xserver-utils x11-utils x11-xkb-utils xauth fonts-dejavu-core \
        at-spi2-core \
    && rm -rf /var/lib/apt/lists/*

# cua-driver clicks and types on that screen. Hermes pins its version and checksum in pm/lock.json, so it
# follows the Hermes base image. Hermes would install it under HERMES_HOME, which is a volume at runtime, so it
# goes into its own directory and HERMES_CUA_DRIVER_CMD points Hermes at it.
RUN cd /opt/hermes \
    && HERMES_HOME=/opt/cua-driver python3 -c 'from pathlib import Path; from pm import ensure, installed_package; \
ensure("cua-driver", explicit=True); \
Path("/usr/local/bin/cua-driver").symlink_to(installed_package("cua-driver").binary)' \
    && chmod -R a+rX /opt/cua-driver \
    && cua-driver --version
ENV HERMES_CUA_DRIVER_CMD=/usr/local/bin/cua-driver

COPY requirements-dev.txt /tmp/requirements-dev.txt
RUN python3 -m venv /opt/devtools \
    && /opt/devtools/bin/pip install --no-cache-dir -r /tmp/requirements-dev.txt \
    && ln -s /opt/devtools/bin/uv /opt/devtools/bin/ruff /opt/devtools/bin/poetry /usr/local/bin/ \
    && rm /tmp/requirements-dev.txt

COPY requirements.txt /tmp/requirements.txt
RUN python3 -m venv /opt/semgrep \
    && /opt/semgrep/bin/pip install --no-cache-dir -r /tmp/requirements.txt \
    && ln -s /opt/semgrep/bin/semgrep /usr/local/bin/semgrep \
    && rm /tmp/requirements.txt
