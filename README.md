[README.md](https://github.com/user-attachments/files/24003673/README.md)
# goDark v1.0.0

**Network Stealth Operations Platform**

A comprehensive privacy and security tool for network identity obfuscation, leak prevention, and stealth operations.

## Overview

goDark is a powerful network stealth platform designed for security professionals, penetration testers, and privacy-conscious users. It provides atomic identity obfuscation with multi-layer leak prevention to ensure your network activities remain private and untraceable.

### Key Features

- **Atomic Identity Obfuscation**: MAC address and hostname spoofing with atomic transitions
- **Multi-Layer Leak Prevention**: DHCP, systemd-resolved, IPv6, and DNS leak protection
- **Advanced Stealth**: TCP/IP fingerprint modification, traffic shaping, and decoy generation
- **Bulletproof Cleanup**: Comprehensive backup and restoration with multiple safety mechanisms
- **Real-Time Monitoring**: Live dashboard with adaptive adjustments
- **Safety First**: Dry-run mode, system verification, and paranoid cleanup options

## Installation

### System Requirements

- **OS**: Linux (Arch, Debian, Ubuntu, Kali)
- **Python**: 3.8 or higher
- **Privileges**: Root/sudo access required

### Install from Source

```bash
# Clone the repository
cd ~/Documents
git clone https://github.com/CraigTheWorst/goDark.git
cd goDark

# Install dependencies
pip install -r requirements.txt

# Install the package
sudo pip install -e .
```

### Verify Installation

```bash
sudo godark --help
```

## Quick Start

### Basic Usage

```bash
# Run with default profile (shadow)
sudo godark

# Maximum stealth (ghost profile)
sudo godark --profile ghost

# Custom interface
sudo godark --interface wlan0 --profile quiet
```

### Safety Testing

```bash
# Dry run (no actual changes)
sudo godark --dry-run

# Verify system compatibility
sudo godark --verify-system

# Check dependencies
sudo godark --check-deps
```

### Emergency Restore

If something goes wrong:

```bash
# Automatic restore (preferred)
sudo godark --restore

# Emergency restore script
sudo ./scripts/EMERGENCY-FULL-RESTORE.sh
```

## Profiles

goDark includes multiple operation profiles:

| Profile | Description | Use Case |
|---------|-------------|----------|
| **ghost** | Maximum stealth, minimal traffic | High-security operations |
| **shadow** | Balanced stealth and usability (default) | General purpose |
| **quiet** | Low noise, moderate obfuscation | Everyday privacy |
| **normal** | Minimal changes, basic protection | Testing/development |

## Core Capabilities

### Identity Obfuscation

- **MAC Address Spoofing**: Randomizes or sets specific MAC addresses atomically
- **Hostname Spoofing**: Changes system hostname with full systemd integration
- **DHCP Management**: Stops DHCP clients during transitions to prevent leaks
- **IPv6 Privacy**: Manages IPv6 temporary addresses and prevents MAC leakage

### Leak Prevention

- **systemd-resolved Control**: Manages DNS resolution to prevent leaks
- **NetworkManager Integration**: Coordinates with NetworkManager for seamless operation
- **ARP/NDP Suppression**: Prevents gratuitous ARP and Neighbor Discovery leaks
- **Service Auditing**: Detects and suppresses leaky network services

### Advanced Stealth

- **TCP/IP Fingerprinting**: Modifies OS fingerprint (6 OS templates available)
- **Traffic Shaping**: Rate limiting, jitter, and padding for traffic analysis resistance
- **Clock Skew Management**: TCP timestamp normalization
- **WiFi Probe Suppression**: Prevents WiFi network discovery leaks

### Safety & Restoration

- **Automatic Backup**: Creates comprehensive system state backups before changes
- **Multiple Restore Paths**: Automatic, manual, and emergency restoration
- **Paranoid Cleanup**: Thorough removal of all traces
- **System Verification**: Pre-flight checks for safety

## Usage Examples

### Pentesting Scenario

```bash
# Start stealth mode before scanning
sudo godark --profile ghost --interface eth0

# In another terminal, perform your operations
# ...

# When done, press Ctrl+C to cleanly restore
```

### Personal Privacy

```bash
# Use shadow profile for balanced privacy
sudo godark --profile shadow

# Your MAC and hostname are now randomized
# System will auto-restore on exit
```

### Testing New Features

```bash
# Safe testing with dry-run
sudo godark --dry-run --profile ghost

# Review what would be changed without applying
```

## Command-Line Options

```
Usage: godark [OPTIONS]

Options:
  --profile PROFILE         Operation profile (ghost|shadow|quiet|normal)
  --interface IFACE         Network interface to target
  --mac MAC                 Specific MAC address to use
  --hostname NAME           Specific hostname to set
  --dry-run                 Test mode - no actual changes
  --verify-system           Check system compatibility
  --paranoid-cleanup        Thorough cleanup on exit
  --check-deps              Verify all dependencies
  --restore                 Restore from backup
  --help                    Show this help message
```

## Safety Considerations

### Important Warnings

- Always test with `--dry-run` first on new systems
- Use `--verify-system` to check compatibility before first run
- Keep emergency restore script accessible
- Understand that network interruption may occur during transitions
- Do not run on production systems without thorough testing

### Backup & Restore

goDark maintains multiple backup mechanisms:

1. **Automatic Backup**: Created before any changes (`data/backups/current_backup.json`)
2. **Timestamped Backups**: Historical backups kept for rollback
3. **Emergency Script**: Standalone bash script for system recovery
4. **Baseline State**: Original system configuration stored for reference

### Legal & Ethical Use

This tool is intended for:

- Authorized penetration testing
- Security research and education
- Personal privacy enhancement
- Defensive security operations
- CTF competitions

**Not intended for:**

- Unauthorized access to systems
- Malicious activities
- Evading law enforcement
- Violating terms of service

Always obtain proper authorization before use.

## Troubleshooting

### Network Not Restored After Exit

```bash
# Run emergency restore
sudo ./scripts/EMERGENCY-FULL-RESTORE.sh

# Or manually restore from backup
sudo godark --restore
```

### MAC Address Not Changing

Ensure interface is down during change:

```bash
# Manual check
sudo ip link show INTERFACE

# If up, bring it down first
sudo ip link set INTERFACE down
```

### Dependencies Missing

```bash
# Check what's missing
sudo godark --check-deps

# Install missing dependencies (see DEPENDENCIES.md)
```

## Data Directories

goDark stores data in the following locations:

```
goDark/
├── data/
│   ├── backups/          # System state backups
│   └── logs/             # Operation logs
```

## Contributing

Contributions are welcome! Please:

1. Fork the repository
2. Create a feature branch
3. Test thoroughly (especially restoration!)
4. Submit a pull request

## Documentation

For more detailed documentation, see:

- `DEPENDENCIES.md` - Detailed dependency information and installation
- `scripts/test_v2.0.0.sh` - Test script for validation

## Version History

### v1.0.0 (Current)

- Initial modular release
- Complete refactoring from monolithic script
- Improved package structure
- Enhanced documentation

## Credits

**Author**: Constantine
**With assistance from**: Claude AI (Anthropic)

## Support

For issues, questions, or contributions:

- GitHub Issues: https://github.com/yourusername/goDark/issues
- Pull Requests: https://github.com/yourusername/goDark/pulls
