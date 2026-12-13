#!/usr/bin/env bash
set -eo pipefail

TAG="${1:?usage: ci-release-notes.sh <tag> [output-file]}"
OUT="${2:-release-notes.md}"

CHANGELOG="${CHANGELOG:-CHANGELOG.md}"
REPO="${GITHUB_REPOSITORY:-ngnsusinn/zalos}"
RELEASE_URL="https://github.com/${REPO}/releases/download/${TAG}"

VERSION="${TAG#v}"

if [ ! -f "${CHANGELOG}" ]; then
    echo "❌ ${CHANGELOG} not found; cannot build release notes" >&2
    exit 1
fi

SECTION="$(awk -v v="${VERSION}" '
    $0 ~ "^## \\[" v "\\]" { grab = 1; next }
    grab && /^## \[/ { exit }
    grab { print }
' "${CHANGELOG}" | awk 'NF { p = 1 } p' )"
SECTION="${SECTION%"${SECTION##*[![:space:]]}"}"

if [ -z "${SECTION}" ]; then
    echo "⚠️  CHANGELOG.md has no '## [${VERSION}]' section — release body will lack changelog text." >&2
    SECTION="_No curated changelog entry for ${VERSION} yet — see the full comparison below._"
fi

PREV="$(git describe --tags --abbrev=0 "${TAG}^" 2>/dev/null || git describe --tags --abbrev=0 2>/dev/null || true)"
if [ "${PREV}" = "${TAG}" ]; then
    PREV=""
fi

RPM_X64="zalos-${VERSION}-1.fc43.x86_64.rpm"
RPM_ARM="zalos-${VERSION}-1.fc43.aarch64.rpm"
DEB_X64="zalos_${VERSION}-1.ubuntu24.04_amd64.deb"
DEB_ARM="zalos_${VERSION}-1.ubuntu24.04_arm64.deb"
APPIMAGE_X64="Zalos-${VERSION}-x86_64.AppImage"
APPIMAGE_ARM="Zalos-${VERSION}-aarch64.AppImage"
NIX_X64="zalos-${VERSION}-x86_64-nixos.tar.gz"
NIX_ARM="zalos-${VERSION}-aarch64-nixos.tar.gz"

{
    echo "${SECTION}"
    echo
    echo "### 📦 Các gói Linux / Linux Packages (\`uname -m\` để xem kiến trúc \`x86_64\` hay \`aarch64\`)"
    echo
    echo "| Định dạng | Hệ điều hành | File x86_64 (Intel/AMD) | File aarch64 (ARM64) |"
    echo "|---|---|---|---|"
    echo "| **RPM** | Fedora, RHEL, openSUSE | [\`${RPM_X64}\`](${RELEASE_URL}/${RPM_X64}) | [\`${RPM_ARM}\`](${RELEASE_URL}/${RPM_ARM}) |"
    echo "| **DEB** | Ubuntu 24.04+, Debian, Mint, Pop!_OS | [\`${DEB_X64}\`](${RELEASE_URL}/${DEB_X64}) | [\`${DEB_ARM}\`](${RELEASE_URL}/${DEB_ARM}) |"
    echo "| **AppImage** | Arch, Manjaro, openSUSE và mọi distro Linux | [\`${APPIMAGE_X64}\`](${RELEASE_URL}/${APPIMAGE_X64}) | [\`${APPIMAGE_ARM}\`](${RELEASE_URL}/${APPIMAGE_ARM}) |"
    echo "| **Nix** | NixOS / Linux dùng Nix | [\`${NIX_X64}\`](${RELEASE_URL}/${NIX_X64}) | [\`${NIX_ARM}\`](${RELEASE_URL}/${NIX_ARM}) |"
    echo
    echo "### 🛠️ Hướng dẫn cài đặt / Installation Guide"
    echo
    echo "#### 1. Fedora / RHEL / openSUSE (\`.rpm\`)"
    echo '```bash'
    echo "# x86_64 (Intel/AMD) — đổi x86_64 thành aarch64 nếu dùng ARM64"
    echo "curl -fLO \"${RELEASE_URL}/${RPM_X64}\""
    echo "sudo dnf install -y \"./${RPM_X64}\""
    echo "# (openSUSE: sudo zypper install -y \"./${RPM_X64}\")"
    echo '```'
    echo
    echo "#### 2. Ubuntu 24.04+ / Debian / Linux Mint / Pop!_OS (\`.deb\`)"
    echo '```bash'
    echo "# amd64 (Intel/AMD) — đổi amd64 thành arm64 nếu dùng ARM64"
    echo "curl -fLO \"${RELEASE_URL}/${DEB_X64}\""
    echo "sudo apt update && sudo apt install -y \"./${DEB_X64}\""
    echo '```'
    echo
    echo "#### 3. Arch Linux / Manjaro / Các distro khác (\`.AppImage\`)"
    echo '```bash'
    echo "# x86_64 (Intel/AMD) — đổi x86_64 thành aarch64 nếu dùng ARM64"
    echo "curl -fLO \"${RELEASE_URL}/${APPIMAGE_X64}\""
    echo "chmod +x \"${APPIMAGE_X64}\""
    echo "./${APPIMAGE_X64}"
    echo "# Nếu hệ thống chưa cài FUSE2: ./${APPIMAGE_X64} --appimage-extract-and-run"
    echo '```'
    echo
    echo "#### 4. NixOS / Nix (\`.tar.gz\` hoặc Flake)"
    echo '```bash'
    echo "# Cách 1: Cài trực tiếp bằng Nix Flake"
    echo "nix profile install \"github:${REPO}/${TAG}\""
    echo
    echo "# Cách 2: Tải gói dựng sẵn (đổi x86_64 thành aarch64 nếu dùng ARM64)"
    echo "curl -fLO \"${RELEASE_URL}/${NIX_X64}\""
    echo "mkdir -p zalos-${VERSION}-nix && tar -xzf \"${NIX_X64}\" -C \"zalos-${VERSION}-nix\""
    echo "./zalos-${VERSION}-nix/bin/zalos"
    echo '```'
    echo
    echo "#### 🔐 Kiểm tra toàn vẹn file (Checksum)"
    echo '```bash'
    echo "curl -fLO \"${RELEASE_URL}/SHA256SUMS\""
    echo "sha256sum -c --ignore-missing SHA256SUMS"
    echo '```'
    if [ -n "${PREV}" ]; then
        echo
        echo "**Full Changelog**: <https://github.com/${REPO}/compare/${PREV}...${TAG}>"
    fi
} > "${OUT}"

echo "===== ${OUT} ====="
cat "${OUT}"
