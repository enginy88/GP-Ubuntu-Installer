# GP-Ubuntu-Installer

Shell utilities for installing the Palo Alto Networks GlobalProtect agent on supported Ubuntu GNOME desktops.

## Supported Environment

- Ubuntu 20.04, 22.04, or 24.04 (GNOME session on X11 or Wayland)
- Local user with sudo privileges (do **not** run as root)
- `sudo`, `dpkg`, `apt-get`, `dpkg-deb`, `gnome-shell`, `gsettings`, `gnome-extensions`, and optionally `openssl` in PATH

## Preparation

1. Obtain the GlobalProtect Linux UI Debian package (`GlobalProtect_UI_deb*.deb`) from your Customer Support Portal (CSP) and place it in the repository root.
2. (Optional) Collect any CA certificates required by your organization:
   - Format: PEM-encoded `.crt`
   - Must represent a CA certificate (`CA:TRUE`)
   - Place alongside the scripts if you plan to use the certificate installer.
3. Verify network access for package installation and certificate updates.

## Usage

### Base installation (no certificates)

```bash
chmod +x gp-ubuntu-installer.sh
./gp-ubuntu-installer.sh
```

### Installation with CA import

```bash
chmod +x gp-ubuntu-installer-cert.sh
./gp-ubuntu-installer-cert.sh
```

Both scripts:

- Validate prerequisites (user privileges, GNOME tooling, Ubuntu version)
- Install the provided GlobalProtect package
- Backup current GNOME dock favorites and attempt to pin GlobalProtect

The certificate-enabled script additionally scans the working directory for `.crt` files, validates them with `openssl`, copies trusted CAs into `/usr/local/share/ca-certificates/`, and runs `update-ca-certificates`.

## Script Differences

| Script | Purpose | Extra Requirements |
| ------ | ------- | ------------------ |
| `gp-ubuntu-installer.sh` | Installs GlobalProtect and updates GNOME favorites | None beyond base prerequisites |
| `gp-ubuntu-installer-cert.sh` | Performs installation **and** imports CA certificates | `openssl` available and valid `.crt` files present |

## Notes

- A backup of GNOME favorites is stored at `favorite-apps.backup` in the working directory.
- If pinning to favorites fails, add the launcher manually via GNOME Shell.
