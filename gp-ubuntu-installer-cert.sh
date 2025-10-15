#!/usr/bin/env bash

# AUTHOR: Engin YUCE <enginy88@gmail.com>
# DESCRIPTION: A helper shell script for installing GlobalProtect on Ubuntu Linux distributions.
# VERSION: 1.0
# LICENSE: Copyright 2025 Engin YUCE. Licensed under the Apache License, Version 2.0.

# Terminal text color variables
txtund=$(tput sgr 0 1)          # Underline
txtbld=$(tput bold)             # Bold
bldred=${txtbld}$(tput setaf 1) # red
bldgrn=${txtbld}$(tput setaf 2) # green
bldyel=${txtbld}$(tput setaf 3) # yellow
txtrst=$(tput sgr0)             # Reset
info="${bldgrn}\n* INFO:${txtrst}"
warn="${bldyel}\n* WARNING:${txtrst}"
err="${bldred}\n* ERROR:${txtrst}"

if [ "$(id -u)" == "0" ]; then
	echo -e "$err GlobalProtect cannot be installed as a root user. Please install the agent as a user with admin privileges.\n"
	exit 1
fi

# Check for sudo
if ! command -v sudo &> /dev/null; then
	echo -e "$err 'sudo' command not found. Please install 'sudo' and try again.\n"
	exit 1
fi

# Check for root privileges
if ! sudo -v &> /dev/null; then
	echo -e "$err This user does not have sudo privileges. Please run as a user with admin privileges.\n"
	exit 1
fi

# Check for dpkg or apt
if ! command -v dpkg &> /dev/null && ! command -v apt-get &> /dev/null && ! command -v dpkg-deb &> /dev/null; then
	echo -e "$err Neither 'dpkg' nor 'apt-get' nor 'dpkg-deb' command found. Please install one of these package managers and try again.\n"
	exit 1
fi

# Check for X11 or Wayland
if [ -z "$XDG_SESSION_TYPE" ]; then
	echo -e "$err Cannot determine display server type. Please ensure you are running a graphical session (X11 or Wayland) and try again.\n"
	exit 1
fi

#check if XDG_SESSION_TYPE is set to x11 or wayland
if [ "$XDG_SESSION_TYPE" != "x11" ] && [ "$XDG_SESSION_TYPE" != "wayland" ]; then
	echo -e "$err Unsupported display server type: $XDG_SESSION_TYPE. Please use X11 or Wayland and try again.\n"
	exit 1
fi

# Check for Gnome Desktop
if [ "$XDG_CURRENT_DESKTOP" != "GNOME" ] && [ "$XDG_CURRENT_DESKTOP" != "ubuntu:GNOME" ]; then
	echo -e "$err This script is designed for GNOME desktop environments. Please switch to GNOME and try again.\n"
	exit 1
fi

# Check for required GNOME commands
if ! command -v gnome-shell &> /dev/null || ! command -v gsettings &> /dev/null || ! command -v gnome-extensions &> /dev/null; then
	echo -e "$err Required GNOME commands ('gnome-shell', 'gsettings', 'gnome-extensions') not found. Please install them and try again.\n"
	exit 1
fi

# Check for openssl command
if ! command -v openssl &> /dev/null; then
	echo -e "$err 'openssl' command not found. Please install 'openssl' and try again.\n"
	exit 1
fi

# Determine Linux Distro and Version
if [ ! -f /etc/os-release ]; then
	echo -e "$err Error: /etc/os-release file not found. Unable to determine Linux distribution.\n"
	exit 1
fi

. /etc/os-release

if [ "$ID" == "ubuntu" ]; then
	if [ -n "$VERSION_ID" ]; then
		linux_ver=${VERSION_ID:0:2}
	else
		echo -e "$err VERSION_ID is not set or empty. Unable to determine Ubuntu version.\n"
		exit 1
	fi
else
	echo -e "$err Unsupported Linux distribution. This script supports Ubuntu only.\n"
	exit 1
fi

if [[ "$linux_ver" != "20" && "$linux_ver" != "22" && "$linux_ver" != "24" ]]; then
	echo -e "$err Unsupported Ubuntu version: $linux_ver. Supported versions are 20, 22, and 24.\n"
	exit 1

fi

# Check if GlobalProtect .deb file exists
if ! ls ./GlobalProtect_UI_deb*.deb 1> /dev/null 2>&1; then
	echo -e "$err GlobalProtect .deb package not found in current directory.\n"
	exit 1
fi

# Check GlobalProtect package version
GP_VERSION=$(dpkg-deb -f GlobalProtect_UI_deb*.deb Version 2>/dev/null)
if [ -z "$GP_VERSION" ]; then
	echo -e "$warn Could not determine GlobalProtect package version.\n"
else
	echo -e "$info Installing GlobalProtect version: $GP_VERSION\n"
fi

# Install GlobalProtect
if ! sudo -E apt-get install -y ./GlobalProtect_UI_deb*.deb; then
	echo -e "$err Failed to install GlobalProtect package.\n"
	exit 1
fi

# Backup current favorites
current_favorites=$(gsettings get org.gnome.shell favorite-apps)
echo -e "$info Backing up current favorites to: favorite-apps.backup\n"
echo "$current_favorites" > favorite-apps.backup

# Set GlobalProtect Icon in the Favorites Bar
if ! gsettings set org.gnome.shell favorite-apps "$(gsettings get org.gnome.shell favorite-apps | sed s/.$//), 'globalprotect.desktop']"; then
	echo -e "$warn Failed to add GlobalProtect to favorites bar. You can manually add it later.\n"
fi

echo -e "$info GlobalProtect Installation Completed!\n"

# Check for .crt files in current directory and process them to add to trusted certificate store
crt_files=(*.crt)
if [ ! -f "${crt_files[0]}" ]; then
	echo -e "$info No .crt files found in current directory. Skipping certificate installation.\n"
else
	valid_certs=0

	# Process each .crt file
	for cert_file in "${crt_files[@]}"; do
		# Check if the file is a valid X.509 certificate
		if ! openssl x509 -in "$cert_file" -noout -text &> /dev/null; then
			echo -e "$err The file is not a valid X.509 certificate: $cert_file\n"
			continue
		fi

		# Check if the certificate is a Certificate Authority (CA)
		if ! openssl x509 -in "$cert_file" -noout -text | grep -q "CA:TRUE"; then
			echo -e "$err The certificate is not a Certificate Authority (CA): $cert_file\n"
			continue
		fi

		# Copy the valid CA certificate to the trusted store
		if sudo cp "$cert_file" /usr/local/share/ca-certificates/; then
			((valid_certs++))
		else
			echo -e "$err Failed to copy file: $cert_file\n"
		fi
	done

	if [ $valid_certs -gt 0 ]; then
		echo -e "$info Updating CA certificates.\n"
		sudo update-ca-certificates
		echo -e "$info Certificate import completed! $valid_certs certificate(s) imported.\n"
	else
		echo -e "$warn No valid certificates were found to import.\n"
	fi
fi

exit 0
