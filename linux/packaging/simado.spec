# The RPM of Simado, from the app as built (`flutter build linux
# --release`) and laid out by package.sh, which calls this:
#
#   rpmbuild -bb --define "app_version 0.2.1" --define "stage <dir>" simado.spec
#
# Nothing is compiled here.
Name:           simado
Version:        %{app_version}
Release:        1
Summary:        Write Markdown and see the formatted page beside it
License:        Proprietary
URL:            https://github.com/ccrethu/simado
BuildArch:      x86_64
# Loaded when the app starts, so not found from the program file.
Requires:       libglvnd-egl
Requires:       libglvnd-gles
Recommends:     xdg-utils

# The app as built: no debug package, nothing stripped or rewritten.
%global debug_package %{nil}
%global __os_install_post %{nil}
%global _build_id_links none
# The libraries that come with the app are its own: not offered to other
# packages, and not asked of the system.
%global __provides_exclude_from ^/opt/simado/.*$
%global __requires_exclude ^lib(flutter_linux_gtk|app|pdfium_printing|.*_plugin)\\.so.*$

%description
Simado is a simple Markdown editor. The text and its formatted page stand
side by side and scroll together. Several files are open in tabs; it
knows tables, task lists and formulas in LaTeX, and comes with a choice
of themes in a light and a dark form.

%install
mkdir -p %{buildroot}
cp -a %{stage}/. %{buildroot}/

%files
/opt/simado
/usr/bin/simado
/usr/share/applications/org.simado.simado.desktop
/usr/share/icons/hicolor/256x256/apps/org.simado.simado.png
/usr/share/icons/hicolor/scalable/apps/org.simado.simado.svg
%doc /usr/share/doc/simado/Licenses.txt
