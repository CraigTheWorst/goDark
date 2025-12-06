# goDark Dependencies

Complete dependency information and installation instructions for goDark.

## System Requirements

### Operating System

- **Supported**: Linux (Arch-based, Debian, Ubuntu, Kali)
- **Kernel**: 3.10+ (for modern networking features)
- **Architecture**: x86_64, ARM64

### Python Version

- **Required**: Python 3.8 or higher
- **Recommended**: Python 3.10+

Check your Python version:

```bash
python3 --version
```

### Privileges

- **Root access required**: Yes
- **Why**: Network interface manipulation, iptables, sysctl modifications

## Python Dependencies

### Required Packages

#### 1. rich (>= 10.0.0)

**Purpose**: Terminal UI, progress bars, tables, and formatted output

**Install**:

```bash
# Arch Linux
sudo pacman -S python-rich

# Debian/Ubuntu
sudo apt install python3-rich

# pip (any distribution)
pip install rich
```

#### 2. psutil (>= 5.8.0)

**Purpose**: System and process monitoring, network interface information

**Install**:

```bash
# Arch Linux
sudo pacman -S python-psutil

# Debian/Ubuntu
sudo apt install python3-psutil

# pip
pip install psutil
```

#### 3. netifaces (>= 0.11.0)

**Purpose**: Network interface enumeration and configuration

**Install**:

```bash
# Arch Linux (via pip, not in official repos)
pip install netifaces --break-system-packages

# Debian/Ubuntu
sudo apt install python3-netifaces

# pip
pip install netifaces
```

#### 4. requests (>= 2.25.0)

**Purpose**: HTTP requests for external IP detection and API calls

**Install**:

```bash
# Arch Linux
sudo pacman -S python-requests

# Debian/Ubuntu
sudo apt install python3-requests

# pip
pip install requests
```

#### 5. PyYAML (>= 5.4.0)

**Purpose**: YAML configuration file parsing

**Install**:

```bash
# Arch Linux
sudo pacman -S python-yaml

# Debian/Ubuntu
sudo apt install python3-yaml

# pip
pip install PyYAML
```

### All Python Dependencies at Once

**Using pip**:

```bash
pip install -r requirements.txt
```

**Manual installation** (all at once):

```bash
# Arch Linux
sudo pacman -S python-rich python-psutil python-requests python-yaml
pip install netifaces --break-system-packages

# Debian/Ubuntu
sudo apt install python3-rich python3-psutil python3-requests python3-yaml python3-netifaces
```

## System Dependencies

### Required System Tools

#### 1. iproute2 (ip command)

**Purpose**: Network interface manipulation, MAC address changes

**Check if installed**:

```bash
which ip
ip --version
```

**Install**:

```bash
# Arch Linux (usually pre-installed)
sudo pacman -S iproute2

# Debian/Ubuntu (usually pre-installed)
sudo apt install iproute2
```

#### 2. iptables

**Purpose**: Firewall rule management, traffic filtering

**Check if installed**:

```bash
which iptables
iptables --version
```

**Install**:

```bash
# Arch Linux
sudo pacman -S iptables

# Debian/Ubuntu
sudo apt install iptables
```

#### 3. systemctl / systemd

**Purpose**: Service management (NetworkManager, systemd-resolved, etc.)

**Check if installed**:

```bash
which systemctl
systemctl --version
```

**Note**: Most modern Linux distributions use systemd by default.

#### 4. sysctl

**Purpose**: Kernel parameter modification (TCP timestamps, TTL, etc.)

**Check if installed**:

```bash
which sysctl
sysctl --version
```

**Usually pre-installed** with the procps package.

### Optional System Tools

#### 1. nmcli (NetworkManager CLI)

**Purpose**: NetworkManager configuration (if using NetworkManager)

**Check if installed**:

```bash
which nmcli
nmcli --version
```

**Install**:

```bash
# Arch Linux
sudo pacman -S networkmanager

# Debian/Ubuntu
sudo apt install network-manager
```

#### 2. tcpdump

**Purpose**: Packet capture for leak verification

**Install**:

```bash
# Arch Linux
sudo pacman -S tcpdump

# Debian/Ubuntu
sudo apt install tcpdump
```

## Verification

### Verify All Dependencies

Run the dependency check:

```bash
sudo godark --check-deps
```

### Manual Verification

Check Python packages:

```bash
python3 -c "import rich; print('rich:', rich.__version__)"
python3 -c "import psutil; print('psutil:', psutil.__version__)"
python3 -c "import netifaces; print('netifaces:', netifaces.__version__)"
python3 -c "import requests; print('requests:', requests.__version__)"
python3 -c "import yaml; print('PyYAML:', yaml.__version__)"
```

Check system tools:

```bash
ip --version
iptables --version
systemctl --version
sysctl --version
```

## Platform-Specific Notes

### Arch Linux

Arch uses rolling releases, so packages are usually up-to-date:

```bash
sudo pacman -Syu
sudo pacman -S python python-rich python-psutil python-requests python-yaml iproute2 iptables
pip install netifaces --break-system-packages
```

### Debian/Ubuntu

```bash
sudo apt update
sudo apt install python3 python3-pip python3-rich python3-psutil python3-requests python3-yaml python3-netifaces iproute2 iptables
```

### Kali Linux

Kali usually has most tools pre-installed:

```bash
sudo apt update
sudo apt install python3-rich python3-psutil python3-requests python3-yaml python3-netifaces
```

## Troubleshooting

### "ModuleNotFoundError: No module named 'rich'"

Install rich:

```bash
pip install rich
```

### "iptables: command not found"

Install iptables:

```bash
# Arch
sudo pacman -S iptables

# Debian/Ubuntu
sudo apt install iptables
```

### "Permission denied" errors

Ensure you're running with sudo:

```bash
sudo godark
```

### "systemctl not found"

Your system may not be using systemd. goDark is designed for systemd-based systems.

### pip installation conflicts with system packages

Use `--break-system-packages` flag (Arch Linux):

```bash
pip install netifaces --break-system-packages
```

Or use virtual environments:

```bash
python3 -m venv venv
source venv/bin/activate
pip install -r requirements.txt
```

## Minimum Working Setup

The absolute minimum to run goDark:

```bash
# Install core Python packages
pip install rich psutil netifaces requests PyYAML

# System already has: ip, iptables, systemctl, sysctl (usually)
```

## Recommended Setup

For full functionality:

```bash
# Python packages
pip install -r requirements.txt

# System tools
sudo pacman -S iproute2 iptables networkmanager tcpdump  # Arch
# OR
sudo apt install iproute2 iptables network-manager tcpdump  # Debian/Ubuntu
```

## Development Dependencies

For development and testing:

```bash
# Testing frameworks
pip install pytest pytest-cov

# Code quality
pip install pylint black mypy

# Documentation
pip install sphinx sphinx-rtd-theme
```

## Version Compatibility

| Package | Minimum | Recommended | Tested |
|---------|---------|-------------|--------|
| Python | 3.8 | 3.10+ | 3.11 |
| rich | 10.0.0 | 13.0+ | 13.7 |
| psutil | 5.8.0 | 5.9+ | 5.9.5 |
| netifaces | 0.11.0 | 0.11.0 | 0.11.0 |
| requests | 2.25.0 | 2.28+ | 2.31 |
| PyYAML | 5.4.0 | 6.0+ | 6.0.1 |

## Support

If you encounter dependency issues:

1. Check this document first
2. Run `sudo godark --check-deps`
3. Verify your Python version: `python3 --version`
4. Check system package versions
5. Open an issue on GitHub with full error output
