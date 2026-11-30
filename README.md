# 🧰 Scripts: Personal Linux Sysadmin & Automation Collection

[![Bash](https://img.shields.io/badge/Bash-BusyBox--safe-4EAA25?logo=gnubash&logoColor=white&style=flat-square)](https://www.gnu.org/software/bash/)
[![Python](https://img.shields.io/badge/Python-3-3776AB?logo=python&logoColor=white&style=flat-square)](https://www.python.org)
[![Platform](https://img.shields.io/badge/Platform-Linux-FCC624?logo=linux&logoColor=black&style=flat-square)](https://kernel.org)
[![License](https://img.shields.io/badge/License-BSD--3--Clause-blue?style=flat-square)](LICENSE.md)

This repository is a curated collection of personal scripts designed for various system administration and automation tasks. The scripts are primarily written in **Bash** and **Python**, focusing on **Linux** environments.

**Please note:** This is a personal project and a work in progress. Not all scripts are actively maintained, and some of my scripts may not be included here yet.

---

## 🚀 Overview

The scripts are designed to be modular and configurable, with clear instructions for usage and automation. They often include features like:

### ✨ Key Features
*   **🔄 Automated Updates:** Scripts for updating system packages and applications.
*   **💾 Backups:** Scripts for backing up websites, databases, and configuration files.
*   **🛡️ Security:** Scripts for managing firewall rules and trusted proxies.
*   **🧰 Utility:** Various helper scripts for tasks like DNS lookups and file synchronization.

---

## 📋 Dependencies

Many scripts in this repository rely on common command-line tools. Please ensure the following are installed on your system:

*   `curl`: For making HTTP requests.
*   `jq`: For parsing JSON data.
*   `rsync`: For file synchronization.
*   `git`: For version control.

---

## 🔐 Secrets Management

**Important:** Never store sensitive information, such as API keys or passwords, directly in your scripts.

Scripts that require sensitive information will have placeholders. For example, in `linux/cloudflare/cloudflare-cache-purge.sh`, you will find:

```bash
CLOUDFLARE_API_TOKEN="YOUR_API_TOKEN"
```

It is highly recommended to replace these placeholders with a secure method of secrets management, such as environment variables or a dedicated secrets management tool.

For example, you can create a `.env` file (which is already ignored by git in this repo):

```bash
# cloudflare.env
export CLOUDFLARE_API_TOKEN="YOUR_API_TOKEN"
```

Then, source the file before running your script:

```bash
source cloudflare.env && ./linux/cloudflare/cloudflare-cache-purge.sh
```

---

## 📂 Directory Structure

The repository is organized as follows:

*   `linux/`: Contains scripts for various Linux distributions and applications.
    *   `AlmaLinux/`, `Alpine Linux/`, `Arch Linux/`, `Debian/`: Distribution-specific scripts.
    *   `Distrobox/`, `iSH/`, `nginx/`, `QNAP/`, `Proxmox/`, `Proxmox Mail Gateway/`: Application-specific scripts.
    *   `backup_wordpress.sh`, `backup-to-git.py`, `backup-to-git-run.sh`: General-purpose backup scripts.
*   `.gitignore`: Excludes common temporary files, packages, and logs.
*   [`LICENSE.md`](LICENSE.md): The BSD 3-Clause License for the repository.
*   `README.md`: A brief introduction to the script collection.

---

## ⭐ Key Scripts

Here are a few key scripts in this collection:

*   **`linux/Arch Linux/system-update.sh`**: Automates daily system updates on Arch Linux, including `pacman` and `yay` packages, and pulls updates for local git repositories.
*   **`linux/Debian/upgrade_npm_trixie.sh`**: Automates the in-place upgrade and repair of Nginx Proxy Manager on Debian, including compiling OpenResty with legacy PCRE support and fixing Python/Node.js version mismatches during a Bookworm to Trixie upgrade.
*   **`linux/Debian/setup-qnap-qsync-debian.sh`**: Automates the installation of the QNAP Qsync client on Debian/Ubuntu systems, handling dependencies and fetching the latest version from QNAP's official feed.
*   **`linux/backup_wordpress.sh`**: A comprehensive script for backing up a WordPress site, including the database and files. It supports remote backups, rotation, and email notifications.
*   **`linux/nginx/update-cloudflare-ips.sh`**: Automatically updates Nginx's trusted proxy list for Cloudflare IPs to ensure correct IP address resolution.
*   **`linux/backup-to-git.py`**: A Python script that uses `rsync` to back up files and directories to a local Git repository and pushes the changes to a remote repository.
*   **`linux/backup-to-git-run.sh`**: A cron wrapper for `backup-to-git.py` that logs the run and sends one email when the backup command times out or exits nonzero (the Python script exits nonzero when the push fails or commits are left unpushed); email is sent only when `EMAIL_ENABLED=true` (the default is false).
*   **`linux/iSH/dns-lookup.py`**: A simple Python script for performing DNS 'A' record lookups using Google's DNS-over-HTTPS service.
*   **`linux/cloudflare/cloudflare-cache-purge.sh`**: A script to purge the Cloudflare cache for a specific zone, with support for both interactive and non-interactive (flag-based) operation.
*   **`linux/batocera/dedupe_roms.py`**: A Python script for intelligent ROM deduplication on Batocera/RetroDeck, using generation, year, region, and file size to determine the best version, with special handling for MAME/FBNeo and handhelds.
*   **`linux/batocera/symlink_roms.sh`**: A Bash script for smart symlinking of ROM folders on Batocera/RetroDeck, consolidating alternative system names and preserving metadata.
*   **`linux/Arch Linux/setup-snapd.sh`**: Automates the installation and configuration of Snapd and the Snap Store on Arch Linux.
*   **`linux/Arch Linux/setup_pacman_proxy.sh`**: Automates the setup of a secure, caching Arch Linux package proxy using `pacoloco` and `nginx`. Supports headless deployment, smart defaults, and high-reliability mirrors.
*   **`linux/Arch Linux/setup_apt_proxy.sh`**: Automates the setup of `apt-cacher-ng` as a caching proxy for Debian/Ubuntu, integrated with the Nginx reverse proxy (add-on to `setup_pacman_proxy.sh`).
*   **`linux/batocera/create_m3u.py`**: A Python script that scans for multi-disc games (e.g., .chd) and generates .m3u playlists, allowing frontends like Batocera to treat them as single entries.
*   **`linux/ollama/ollama_bench.sh`**: A performance benchmarking script for models served by the Ollama API, calculating TTFT, prefill speed, and decode speed.
*   **`linux/Proxmox/update-proxmox-cloudflare-ips.sh`**: Automates the update of a Proxmox Firewall IPSet with the latest Cloudflare IP ranges.
*   **`linux/Proxmox/proxmox_vm_lxc_watchdog.sh`**: A watchdog script for Proxmox that monitors VMs and LXC containers, automatically restarting those that are stopped but configured to start on boot.
*   **`linux/Alpine Linux/restic_backup.sh`**: Automates backups to a Restic repository on Alpine Linux, including database dumps and rotation.
*   **`linux/Alpine Linux/apk-autoupdate-cron`**: Runs the nightly Alpine apk-autoupdate, logs the output and sends an email alert when the update fails.
*   **`linux/Proxmox Mail Gateway/pmg_backup.sh`**: Backs up the Proxmox Mail Gateway configuration with `pmgbackup`, rotates the local copies, can rsync each backup to a remote host and rotate it there, and sends one failure email naming the failed step (optional success email, `--test-email` to check delivery). Settings go in a root-owned config file (see `linux/Proxmox Mail Gateway/pmg_backup.md`).
*   **`linux/Debian/TrueNAS_SCALE/update_sd_grub.sh`**: Automates updating the Legacy GRUB bootloader on an internal SD card for TrueNAS SCALE (HP MicroServer Gen8 workaround).
*   **`linux/QNAP/qnap_realtime_sync.sh`**: A real-time sync daemon for QNAP NAS that monitors directories with `inotifywait` and synchronizes changes to a TrueNAS rsync target, with debouncing, automatic retries, a circuit breaker, CPU/IO and bandwidth throttling, watch exclusions, log rotation, and SMTP failure alerts. Site-specific settings go in an optional config file (see `linux/QNAP/qnap_realtime_sync.conf.example`).

---

## ⚡ Getting Started

To use any of these scripts, you can clone this repository and then execute the desired script. Most scripts include a documentation header explaining their specific usage, configuration, and any dependencies.

For example, to use the Arch Linux system update script:

```bash
chmod +x linux/Arch\ Linux/system-update.sh
./linux/Arch\ Linux/system-update.sh
```

Please read the comments at the beginning of each script for detailed instructions.

---

## 🛠️ Development Conventions

*   **Shell Scripts:** Scripts are written in Bash and are designed to be POSIX-compliant where possible. They use `set -o errexit -o nounset -o pipefail` for robustness. All scripts must be compatible with the strict Alpine Linux BusyBox shell.
*   **Python Scripts:** Scripts are written in Python 3 and use standard libraries where possible.
*   **Commenting:** Scripts should be well-commented to ensure clarity and maintainability. The preferred commenting style includes:
    *   **Header:** A comprehensive header at the beginning of each script with the following sections:
        *   Shebang (e.g., `#!/usr/bin/env bash`)
        *   Script name
        *   A descriptive title
        *   Copyright and License information
        *   Author information
        *   A detailed description of the script's purpose, features, and usage with examples.
    *   **Section comments:** Use comments to divide the script into logical sections (e.g., `--- Configuration ---`, `--- Core Functions ---`).
    *   **Function comments:** Add a comment above each function explaining its purpose and parameters.
    *   **In-line comments:** Use in-line comments to explain complex or non-obvious lines of code.

---

## 🔍 Troubleshooting

*   **Script execution errors:** Ensure that the scripts in `~/.local/bin` are executable (`chmod +x <script>`).
*   **Missing dependencies:** If a script fails due to a missing command, please install the required dependency using your system's package manager.
*   **Backup script failures:** If a backup script fails, check the script's log output for any error messages from the underlying tools (e.g., `rsync`, `mysqldump`).

---

## ⚠️ Disclaimer

These scripts are provided "as is" without warranty of any kind, express or implied. The author is not liable for any damages arising from the use of these scripts.

---

## 📜 License

Copyright (c) 2024-2026 Rámon van Raaij.

This project is licensed under the BSD 3-Clause License - see the [`LICENSE.md`](LICENSE.md) file for details.

---

## 🤝 Credits & Maintenance

Developed and maintained by **[Rámon van Raaij](https://ramon.vanraaij.eu)** (2024-2026).

*   **🦋 Bluesky:** [@ramonvanraaij.nl](https://bsky.app/profile/ramonvanraaij.nl)
*   **🐙 GitHub:** [@ramonvanraaij](https://github.com/ramonvanraaij)
*   **🌐 Website:** [ramon.vanraaij.eu](https://ramon.vanraaij.eu)

---

## ☕ Buy me a Coffee

If you found this project helpful, informative, or if it saved you some time, consider supporting my work! Your support motivates me to keep building and sharing.

*   **💳 [Bunq.me](https://bunq.me/ramonvanraaij)** (iDeal, Bancontact, Cards)
*   **🅿️ [PayPal](http://paypal.me/ramonvanraaij)**

Thank you for your support! ❤️
