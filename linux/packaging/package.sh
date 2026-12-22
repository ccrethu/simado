#!/bin/sh
# Packs the Linux app as built into what people install:
#
#   package.sh <version> <bundle> <out> [tar] [deb] [rpm] [appimage]
#
# <bundle>: the folder `flutter build linux --release` wrote
# (build/linux/x64/release/bundle); <out>: where the packages go.
# Without a format, all four. Each needs its tool: tar; dpkg-deb;
# rpmbuild; appimagetool (or $APPIMAGETOOL). The "Linux packages" workflow
# runs this in a Rocky Linux 9 container, so that what it builds starts on
# Rocky 9 and everything newer.
#
# Installed, the app is in /opt/simado, with "simado" on the PATH,
# an entry in the menu and the licences in /usr/share/doc/simado.
set -eu

version=$1
bundle=$(cd "$2" && pwd)
mkdir -p "$3"
out=$(cd "$3" && pwd)
shift 3
[ $# -gt 0 ] || set -- tar deb rpm appimage

here=$(cd "$(dirname "$0")" && pwd)
app=$(cd "$here/../.." && pwd)
id=org.simado.simado
summary='Write Markdown and see the formatted page beside it'
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT

[ -x "$bundle/simado" ] || {
  echo "no built app in $bundle" >&2
  exit 1
}

# The licences of everything the app is built from, as one text.
python3 "$app/tool/licenses_text.py" \
  "$bundle/data/flutter_assets/NOTICES.Z" "$work/Licenses.txt" "$version" \
  "DejaVu fonts=$app/assets/fonts/LICENSE" \
  "PDFium=$bundle/../pdfium-src/LICENSE"

# The files as they are installed, below the folder given.
stage() {
  dest=$1
  mkdir -p "$dest/opt" "$dest/usr/bin" "$dest/usr/share/applications" \
    "$dest/usr/share/icons/hicolor/256x256/apps" \
    "$dest/usr/share/icons/hicolor/scalable/apps" \
    "$dest/usr/share/doc/simado"
  cp -R "$bundle" "$dest/opt/simado"
  ln -s /opt/simado/simado "$dest/usr/bin/simado"
  cp "$here/$id.desktop" "$dest/usr/share/applications/"
  cp "$app/linux/runner/resources/app_icon.png" \
    "$dest/usr/share/icons/hicolor/256x256/apps/$id.png"
  cp "$app/tool/icon/app_icon.svg" \
    "$dest/usr/share/icons/hicolor/scalable/apps/$id.svg"
  cp "$work/Licenses.txt" "$dest/usr/share/doc/simado/"
  chmod -R u=rwX,go=rX "$dest"
}

for format in "$@"; do
  case $format in
    tar)
      # To unpack anywhere and start ./simado; nothing is installed.
      name=simado-$version-linux-x64
      mkdir -p "$work/tar"
      cp -R "$bundle" "$work/tar/$name"
      cp "$work/Licenses.txt" "$work/tar/$name/"
      chmod -R u=rwX,go=rX "$work/tar/$name"
      tar -C "$work/tar" --owner=0 --group=0 --numeric-owner \
        -czf "$out/$name.tar.gz" "$name"
      ;;
    deb)
      # Debian, Ubuntu, Mint.
      root=$work/deb
      stage "$root"
      mkdir -p "$root/DEBIAN"
      size=$(du -sk "$root" | cut -f1)
      cat > "$root/DEBIAN/control" <<EOF
Package: simado
Version: $version
Architecture: amd64
Maintainer: Rene Thuemmler <ccrethu@users.noreply.github.com>
Installed-Size: $size
Depends: libc6 (>= 2.34), libstdc++6, libgtk-3-0, libglib2.0-0, libegl1, libgles2
Recommends: xdg-utils
Section: editors
Priority: optional
Homepage: https://github.com/ccrethu/simado
Description: $summary
 Simado is a simple Markdown editor. The text and its formatted page stand
 side by side and scroll together. Several files are open in tabs; it
 knows tables, task lists and formulas in LaTeX, and comes with a choice
 of themes in a light and a dark form.
EOF
      dpkg-deb --root-owner-group --build "$root" \
        "$out/simado_${version}_amd64.deb"
      ;;
    rpm)
      # Rocky Linux, AlmaLinux, RHEL (9 and newer), Fedora.
      root=$work/rpm
      stage "$root/stage"
      rpmbuild -bb --define "_topdir $root/build" \
        --define "app_version $version" --define "stage $root/stage" \
        "$here/simado.spec"
      cp "$root"/build/RPMS/x86_64/simado-"$version"-1*.rpm \
        "$out/simado-$version-1.x86_64.rpm"
      ;;
    appimage)
      # One file that starts on any distribution (it uses the system's
      # GTK 3, as the other packages do).
      root=$work/Simado.AppDir
      stage "$root"
      cp "$here/$id.desktop" "$root/"
      cp "$app/linux/runner/resources/app_icon.png" "$root/$id.png"
      ln -s "$id.png" "$root/.DirIcon"
      cat > "$root/AppRun" <<'EOF'
#!/bin/sh
exec "$(dirname "$(readlink -f "$0")")/opt/simado/simado" "$@"
EOF
      chmod +x "$root/AppRun"
      rm "$root/usr/bin/simado"
      ln -s ../../opt/simado/simado "$root/usr/bin/simado"
      ARCH=x86_64 ${APPIMAGETOOL:-appimagetool} --no-appstream "$root" \
        "$out/Simado-$version-x86_64.AppImage"
      ;;
    *)
      echo "unknown format: $format" >&2
      exit 1
      ;;
  esac
done
ls -l "$out"
