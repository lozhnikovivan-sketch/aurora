#!/bin/sh
# Builds a Godot project into signed RPM packages for Aurora OS.
# Runs inside the hub.omp.ru/public/sdk-build-tools container (needs apptool + curl).
#
# Usage: ci/build_rpm.sh [VERSION] [ARCH...]
#   VERSION  package version, e.g. 1.2.0 (default: 0.1.0)
#   ARCH     x86_64, aarch64 or armv7hl (default: x86_64 emulator)
set -eu

GODOT_RELEASE_URL="https://github.com/savegame/godot/releases/download/4.7.2-auroraos1"
GODOT_X86_RELEASE_URL="https://github.com/infernogood/godot-to-aurora/releases/download/engine-4.7.2-auroraos1"
GODOT_X86_SHA256="95b1fd82768d055005163b27d4756fcea4a30323e3dab48ad6301e07654c7490"
GODOT_EDITOR_FILE="Godot_v4.7.2-auroraos1_linux.x86_64"
PCK_PRESET_NAME="Linux"
SPEC_FILE="rpm/ru.pmifi.godotdemo.spec"
CACHE_DIR="${CACHE_DIR:-/tmp/godot-aurora-cache}"

if [ "$#" -gt 0 ]; then
    VERSION="$1"
elif [ -s .version ]; then
    VERSION="$(cat .version)"
else
    VERSION="0.1.0"
fi
if [ "$#" -gt 0 ]; then
    shift
fi
ARCHITECTURES="${*:-x86_64}"

download_if_missing() {
    file_name="$1"
    release_url="${2:-${GODOT_RELEASE_URL}}"
    if [ ! -s "${CACHE_DIR}/${file_name}" ]; then
        echo ">> Downloading ${file_name}"
        curl -fSL --retry 3 -o "${CACHE_DIR}/${file_name}" "${release_url}/${file_name}"
    fi
}

mkdir -p "${CACHE_DIR}" build out

echo ">> Package version: ${VERSION}, architectures: ${ARCHITECTURES}"
# Regenerate the packaging specification with native x86_64 library support.
cat > "${SPEC_FILE}" <<'AURORA_RPM_SPEC'
%define __requires_exclude ^(libfreetype[.]so.*|libxkbcommon[.]so.*)$
%define __provides_exclude_from ^%{_datadir}/%{name}/lib/.*$

Name: ru.pmifi.godotdemo
Summary: Godot demo application for Aurora OS
Version: 0.1.0
Release: 1
License: BSD 3-Clause

%global debug_package %{nil}
%define __os_install_post %{nil}

%description
%{summary}

%prep

%build

%install
PROJECT_DIR="$(pwd)"
if [ ! -d "${PROJECT_DIR}/icons" ]; then
    PROJECT_DIR="$(cd ../.. && pwd)"
fi

install -m 0644 -D "${PROJECT_DIR}/icons/86.png"  %{buildroot}%{_datadir}/icons/hicolor/86x86/apps/%{name}.png
install -m 0644 -D "${PROJECT_DIR}/icons/108.png" %{buildroot}%{_datadir}/icons/hicolor/108x108/apps/%{name}.png
install -m 0644 -D "${PROJECT_DIR}/icons/128.png" %{buildroot}%{_datadir}/icons/hicolor/128x128/apps/%{name}.png
install -m 0644 -D "${PROJECT_DIR}/icons/172.png" %{buildroot}%{_datadir}/icons/hicolor/172x172/apps/%{name}.png

install -m 0644 -D "${PROJECT_DIR}/build/game.pck" %{buildroot}%{_datadir}/%{name}/resources.pck
install -m 0644 -D "${PROJECT_DIR}/rpm/%{name}.desktop" %{buildroot}%{_datadir}/applications/%{name}.desktop

install -m 0755 -D "${PROJECT_DIR}/build/godot-template" %{buildroot}%{_bindir}/%{name}
"${PROJECT_DIR}/build/patchelf" --force-rpath --set-rpath %{_datadir}/%{name}/lib %{buildroot}%{_bindir}/%{name}

SYSROOT=""
for candidate in /opt/cross/%{_target_platform}/sys-root /opt/cross/%{_target_cpu}-*/sys-root; do
    if [ -d "${candidate}" ]; then
        SYSROOT="${candidate}"
        break
    fi
done
echo "Target sysroot: ${SYSROOT:-not found}"

mkdir -p %{buildroot}%{_datadir}/%{name}/lib
for library in libfreetype libxkbcommon; do
    library_found=no
    if [ -n "${SYSROOT}" ]; then
        for library_file in "${SYSROOT}"/usr/lib64/${library}.so.* "${SYSROOT}"/usr/lib/${library}.so.*; do
            if [ -f "${library_file}" ]; then
                install -m 0755 -D "${library_file}" -t %{buildroot}%{_datadir}/%{name}/lib/
                library_found=yes
            fi
        done
    fi
    if [ "%{_target_cpu}" = x86_64 ]; then
        case "${library}" in
            libxkbcommon) soname=libxkbcommon.so.0 ;;
            libfreetype) soname=libfreetype.so.6 ;;
        esac
        libdir="%{buildroot}%{_datadir}/%{name}/lib"
        if [ ! -f "${libdir}/${soname}" ]; then
            for library_file in /usr/lib64/${soname} /usr/lib/${soname} /usr/lib/x86_64-linux-gnu/${soname} /usr/lib64/${soname}.* /usr/lib/${soname}.*; do
                if [ -f "${library_file}" ]; then
                    install -m 0755 -D "${library_file}" "${libdir}/${soname}"
                    library_found=yes
                    break
                fi
            done
        fi
        if [ "${library}" = libxkbcommon ] && [ ! -s "${libdir}/${soname}" ]; then
            echo "ERROR: native x86_64 libxkbcommon.so.0 not found in SDK image" >&2
            exit 1
        fi
    fi
    if [ "${library_found}" = no ]; then
        echo "WARNING: ${library} not found in target sysroot or native SDK directories"
    fi
done

%files
%{_datadir}/icons/hicolor/86x86/apps/%{name}.png
%{_datadir}/icons/hicolor/108x108/apps/%{name}.png
%{_datadir}/icons/hicolor/128x128/apps/%{name}.png
%{_datadir}/icons/hicolor/172x172/apps/%{name}.png
%{_datadir}/%{name}
%{_datadir}/applications/%{name}.desktop
%{_bindir}/%{name}
AURORA_RPM_SPEC
sed -i "s/^Version:.*/Version: ${VERSION}/" "${SPEC_FILE}"

download_if_missing "${GODOT_EDITOR_FILE}"
chmod +x "${CACHE_DIR}/${GODOT_EDITOR_FILE}"

echo ">> Importing resources (ETC2/ASTC textures)"
"${CACHE_DIR}/${GODOT_EDITOR_FILE}" --headless --import || true

# Include raw JSON game resources, which Godot does not export by default.
sed -i 's/^include_filter=""$/include_filter="*.json"/' export_presets.cfg
# Use the game's name in the launcher; retain the existing RPM identifier.
sed -i 's/^Name=Godot Demo$/Name=td-game/' rpm/ru.pmifi.godotdemo.desktop

echo ">> Exporting PCK"
"${CACHE_DIR}/${GODOT_EDITOR_FILE}" --headless --export-pack "${PCK_PRESET_NAME}" build/game.pck
if [ ! -s build/game.pck ]; then
    echo "ERROR: build/game.pck was not created" >&2
    exit 1
fi

PATCHELF_ARCHIVE="patchelf-0.18.0-x86_64.tar.gz"
if [ ! -s "${CACHE_DIR}/${PATCHELF_ARCHIVE}" ]; then
    echo ">> Downloading patchelf"
    curl -fSL --retry 3 -o "${CACHE_DIR}/${PATCHELF_ARCHIVE}" \
        "https://github.com/NixOS/patchelf/releases/download/0.18.0/${PATCHELF_ARCHIVE}"
fi
tar -xzf "${CACHE_DIR}/${PATCHELF_ARCHIVE}" -C build ./bin/patchelf
mv build/bin/patchelf build/patchelf
chmod +x build/patchelf

SIGN_KEY="certs/regular_key.pem"
SIGN_CERT="certs/regular_cert.pem"
echo ">> Using signing key ${SIGN_KEY} and certificate ${SIGN_CERT}"

for architecture in ${ARCHITECTURES}; do
    template_url="${GODOT_RELEASE_URL}"
    build_flag="--${architecture}"
    case "${architecture}" in
        x86_64)
            template_file="auroraos_release.x86_64"
            template_url="${GODOT_X86_RELEASE_URL}"
            build_flag="--x64"
            ;;
        aarch64) template_file="auroraos_release.arm64" ;;
        armv7hl) template_file="auroraos_release.arm32" ;;
        *)
            echo "ERROR: unsupported architecture: ${architecture}" >&2
            exit 1
            ;;
    esac

    echo ">> Building RPM for ${architecture}"
    download_if_missing "${template_file}" "${template_url}"
    if [ "${architecture}" = x86_64 ]; then
        printf '%s  %s\n' "${GODOT_X86_SHA256}" "${CACHE_DIR}/${template_file}" | sha256sum -c -
    fi
    cp "${CACHE_DIR}/${template_file}" build/godot-template

    rm -rf RPMS
    apptool build -s "${SPEC_FILE}" "${build_flag}" --nosign --noval

    if ! ls RPMS/*.rpm >/dev/null 2>&1; then
        echo "ERROR: apptool did not produce RPMS/*.rpm for ${architecture}" >&2
        exit 1
    fi

    if ! ls RPMS/*."${architecture}".rpm >/dev/null 2>&1; then
        echo "ERROR: no RPM with expected architecture ${architecture}" >&2
        exit 1
    fi

    echo ">> Signing RPM for ${architecture}"
    echo "" | apptool sign --key "${SIGN_KEY}" --cert "${SIGN_CERT}" RPMS/*.rpm

    echo ">> Validating signed RPM for ${architecture}"
    apptool validate -p regular --color auto RPMS/*.rpm

    cp RPMS/*.rpm out/
done

echo ">> Done. Packages:"
ls -l out/
