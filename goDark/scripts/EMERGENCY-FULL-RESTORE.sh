#!/bin/bash
################################################################################
# EMERGENCY_FULL_RESTORE.sh
# Complete system restoration for goDark v2.0.0
# Run this if --cleanup fails or system is in unknown state
#
# Features:
# - Comprehensive error checking
# - Verification after every step
# - Clear success/failure reporting
# - Final state verification
# - Exit code: 0=success, 1=errors occurred
################################################################################

set -u  # Error on undefined variables

# Color codes for output
readonly RED='\033[0;31m'
readonly GREEN='\033[0;32m'
readonly YELLOW='\033[1;33m'
readonly BLUE='\033[0;34m'
readonly CYAN='\033[0;36m'
readonly BOLD='\033[1m'
readonly NC='\033[0m' # No Color

# Counters
SUCCESS_COUNT=0
WARNING_COUNT=0
ERROR_COUNT=0

# Arrays to track what happened
declare -a SUCCESSES
declare -a WARNINGS
declare -a ERRORS

BASELINE_FILE="$HOME/.godark/backup/baseline_state.json"
BACKUP_FILE="$HOME/.godark/backup/backup_latest.json"
DEFAULT_MANAGER="systemd-networkd"
BASELINE_LOADED=false
declare -A BASELINE_EXISTS
declare -A BASELINE_UNIT
declare -A BASELINE_ACTIVE

################################################################################
# Helper Functions
################################################################################

print_header() {
    echo -e "\n${CYAN}========================================${NC}"
    echo -e "${BOLD}${BLUE}$1${NC}"
    echo -e "${CYAN}========================================${NC}\n"
}

print_step() {
    echo -e "${BOLD}[$1] $2${NC}"
}

success() {
    echo -e "  ${GREEN}✓${NC} $1"
    SUCCESSES+=("$1")
    ((SUCCESS_COUNT++))
}

warning() {
    echo -e "  ${YELLOW}⚠${NC} $1"
    WARNINGS+=("$1")
    ((WARNING_COUNT++))
}

error() {
    echo -e "  ${RED}✗${NC} $1"
    ERRORS+=("$1")
    ((ERROR_COUNT++))
}

info() {
    echo -e "  ${CYAN}ℹ${NC} $1"
}

verify_command() {
    local description="$1"
    local expected="$2"
    local actual="$3"

    if [[ "$actual" == "$expected" ]]; then
        success "$description: $actual"
        return 0
    else
        error "$description: Expected '$expected', got '$actual'"
        return 1
    fi
}

load_baseline_state() {
    local output
    BASELINE_EXISTS=()
    BASELINE_UNIT=()
    BASELINE_ACTIVE=()
    output=$(
        BASELINE_FILE="$BASELINE_FILE" BACKUP_FILE="$BACKUP_FILE" python3 - <<'PY'
import json
import os

baseline_path = os.path.expanduser(os.environ.get('BASELINE_FILE', ''))
backup_path = os.path.expanduser(os.environ.get('BACKUP_FILE', ''))
data = None

if baseline_path and os.path.exists(baseline_path):
    try:
        with open(baseline_path, 'r') as fh:
            data = json.load(fh)
    except Exception:
        data = None

if data is None and backup_path and os.path.exists(backup_path):
    try:
        with open(backup_path, 'r') as fh:
            backup = json.load(fh)
        data = backup.get('baseline_state')
    except Exception:
        data = None

if data is None:
    data = {'default_manager': 'systemd-networkd', 'services': {}}

print(f"DEFAULT_MANAGER::{data.get('default_manager', 'systemd-networkd')}")

for name, info in data.get('services', {}).items():
    exists = 1 if info.get('exists') else 0
    unit_state = info.get('unit_file_state', 'disabled')
    active_state = info.get('active_state', 'inactive')
    print(f"SERVICE::{name}::{exists}::{unit_state}::{active_state}")
PY
    ) || true

    if [[ -z "$output" ]]; then
        warning "Unable to read baseline state, using safe defaults"
        DEFAULT_MANAGER="systemd-networkd"
        BASELINE_LOADED=false
        return
    fi

    while IFS= read -r line; do
        if [[ "$line" == DEFAULT_MANAGER::* ]]; then
            DEFAULT_MANAGER="${line#DEFAULT_MANAGER::}"
            [[ -z "$DEFAULT_MANAGER" ]] && DEFAULT_MANAGER="systemd-networkd"
        elif [[ "$line" == SERVICE::* ]]; then
            local payload="${line#SERVICE::}"
            IFS='::' read -r svc exists unit_state active_state <<< "$payload"
            BASELINE_EXISTS["$svc"]="$exists"
            BASELINE_UNIT["$svc"]="$unit_state"
            BASELINE_ACTIVE["$svc"]="$active_state"
        fi
    done <<< "$output"

    BASELINE_LOADED=true
    info "Baseline default manager: $DEFAULT_MANAGER"
}

################################################################################
# Main Restoration Functions
################################################################################

restore_hostname() {
    print_step "1/7" "Restoring Hostname"

    # Try to detect original hostname from backup
    if [[ -f "$HOME/.godark/backup/backup_latest.json" ]]; then
        ORIGINAL_HOSTNAME=$(grep -oP '"hostname":\s*"\K[^"]+' "$HOME/.godark/backup/backup_latest.json" | head -1)
        info "Detected original hostname from backup: $ORIGINAL_HOSTNAME"
    else
        # Fallback to omarchypc (default)
        ORIGINAL_HOSTNAME="omarchypc"
        warning "No backup found, using default: $ORIGINAL_HOSTNAME"
    fi

    # Step 1: Update /etc/hostname
    if echo "$ORIGINAL_HOSTNAME" | sudo tee /etc/hostname > /dev/null; then
        info "Written to /etc/hostname"
    else
        error "Failed to write /etc/hostname"
        return 1
    fi

    # Verify /etc/hostname
    local file_hostname
    file_hostname=$(cat /etc/hostname 2>/dev/null)
    verify_command "File /etc/hostname" "$ORIGINAL_HOSTNAME" "$file_hostname"

    # Step 2: Set running hostname with hostnamectl
    if sudo hostnamectl set-hostname "$ORIGINAL_HOSTNAME" 2>/dev/null; then
        info "Set via hostnamectl"
    else
        error "hostnamectl failed"
        return 1
    fi

    # Verify hostnamectl
    local ctl_hostname
    ctl_hostname=$(hostnamectl hostname 2>/dev/null)
    verify_command "Hostnamectl hostname" "$ORIGINAL_HOSTNAME" "$ctl_hostname"

    # Step 3: Update /etc/hosts
    if sudo sed -i "s/127.0.1.1.*/127.0.1.1\t${ORIGINAL_HOSTNAME}.local ${ORIGINAL_HOSTNAME}/g" /etc/hosts; then
        info "Updated /etc/hosts"
    else
        warning "/etc/hosts update failed (may not exist)"
    fi

    # Final verification
    local running_hostname
    running_hostname=$(hostname)
    if [[ "$running_hostname" == "$ORIGINAL_HOSTNAME" ]]; then
        success "Hostname fully restored to: $running_hostname"
        return 0
    else
        error "Hostname mismatch: running=$running_hostname, expected=$ORIGINAL_HOSTNAME"
        return 1
    fi
}

remove_llmnr_config() {
    print_step "2/7" "Removing goDark LLMNR/mDNS Config"

    local config_file="/etc/systemd/resolved.conf.d/00-godark-no-llmnr.conf"

    if [[ -f "$config_file" ]]; then
        if sudo rm -f "$config_file"; then
            success "Removed: $config_file"

            # Restart systemd-resolved to apply
            if sudo systemctl restart systemd-resolved 2>/dev/null; then
                success "systemd-resolved restarted (LLMNR/mDNS restored)"
            else
                warning "systemd-resolved restart failed"
            fi
            return 0
        else
            error "Failed to remove: $config_file"
            return 1
        fi
    else
        info "Config file not found (already clean)"
        return 0
    fi
}

restore_services() {
    print_step "3/7" "Reapplying baseline service state"

    local service_list=()
    if [[ ${#BASELINE_EXISTS[@]} -gt 0 ]]; then
        for svc in "${!BASELINE_EXISTS[@]}"; do
            service_list+=("$svc")
        done
    else
        service_list=("systemd-networkd" "systemd-resolved" "NetworkManager" "avahi-daemon" "cups-browsed")
    fi

    local service_errors=0
    local processed=0

    for service in "${service_list[@]}"; do
        info "Processing: $service"

        local exists="${BASELINE_EXISTS[$service]:-1}"
        local unit_state="${BASELINE_UNIT[$service]:-disabled}"
        local active_state="${BASELINE_ACTIVE[$service]:-inactive}"

        if [[ "$exists" == "0" ]]; then
            info "  ${service}: Not present in baseline (skipping)"
            continue
        fi

        if ! systemctl list-unit-files "${service}.service" 2>/dev/null | grep -q "^${service}.service"; then
            info "  ${service}: Service not installed (skipping)"
            continue
        fi

        if [[ "$unit_state" != "masked" ]]; then
            sudo systemctl unmask "${service}.service" &>/dev/null
            sudo systemctl unmask "${service}.socket" &>/dev/null
        fi

        if [[ "$unit_state" == "masked" ]]; then
            sudo systemctl stop "${service}.service" &>/dev/null
            sudo systemctl mask "${service}.service" &>/dev/null
            sudo systemctl mask "${service}.socket" &>/dev/null
            success "  ${service}: Masked per baseline"
            ((processed++))
            continue
        fi

        if [[ "$unit_state" == "enabled" || "$unit_state" == "enabled-runtime" || "$unit_state" == "indirect" ]]; then
            sudo systemctl enable "${service}.service" &>/dev/null
        elif [[ "$unit_state" == "disabled" ]]; then
            sudo systemctl disable "${service}.service" &>/dev/null
        fi

        if [[ "$active_state" == "active" ]]; then
            if sudo systemctl restart "${service}.service" &>/dev/null; then
                success "  ${service}: Running"
            else
                warning "  ${service}: Failed to start"
                ((service_errors++))
            fi
        else
            if sudo systemctl stop "${service}.service" &>/dev/null; then
                success "  ${service}: Stopped"
            else
                warning "  ${service}: Failed to stop"
                ((service_errors++))
            fi
        fi

        ((processed++))
    done

    if [[ $processed -eq 0 ]]; then
        warning "No services processed (baseline unavailable)"
        return 1
    elif [[ $service_errors -eq 0 ]]; then
        success "Service baseline applied successfully"
        return 0
    else
        warning "$service_errors service(s) had issues"
        return 1
    fi
}

flush_iptables() {
    print_step "4/7" "Flushing iptables Rules"

    # Remove goDark-specific chains
    sudo iptables -t nat -F TOR 2>/dev/null
    sudo iptables -t nat -D OUTPUT -j TOR 2>/dev/null
    sudo iptables -t nat -X TOR 2>/dev/null

    # Flush all rules (be careful - this removes ALL iptables rules)
    if sudo iptables -F && sudo iptables -X; then
        info "All iptables rules flushed"
    else
        error "iptables flush failed"
        return 1
    fi

    # Verify no goDark chains remain
    local nat_output
    nat_output=$(sudo iptables -t nat -L -n 2>/dev/null)

    if echo "$nat_output" | grep -qi "TOR\|GODARK"; then
        error "goDark chains still present in iptables"
        return 1
    else
        success "iptables clean (no goDark chains)"
        return 0
    fi
}

remove_tc_rules() {
    print_step "5/7" "Removing Traffic Control (tc) Rules"

    local ifaces
    ifaces=$(ip link show | grep -oP '^\d+: \K[^:]+' | grep -v lo)

    if [[ -z "$ifaces" ]]; then
        warning "No interfaces found"
        return 1
    fi

    local tc_errors=0
    for iface in $ifaces; do
        if sudo tc qdisc del dev "$iface" root 2>/dev/null; then
            success "  $iface: tc rules removed"
        else
            # This is actually normal if no tc rules exist
            info "  $iface: No tc rules to remove (ok)"
        fi
    done

    if [[ $tc_errors -eq 0 ]]; then
        success "All tc rules processed"
        return 0
    else
        warning "$tc_errors interface(s) had tc errors"
        return 1
    fi
}

restore_mac_addresses() {
    print_step "6/7" "Checking MAC Addresses"

    # Check if we have a backup
    if [[ -f "$HOME/.godark/backup/backup_latest.json" ]]; then
        info "Backup found, checking MACs..."

        # Extract original MACs from backup
        local backup_file="$HOME/.godark/backup/backup_latest.json"

        # Get interfaces with original MACs
        local ifaces
        ifaces=$(ip link show | grep -oP '^\d+: \K[^:]+' | grep -v lo)

        local mac_ok=true
        for iface in $ifaces; do
            # Try to get original MAC from backup
            local original_mac
            original_mac=$(grep -A 5 "\"$iface\"" "$backup_file" | grep -oP '".*":\s*"\K[0-9a-fA-F:]+' | head -1)

            if [[ -n "$original_mac" ]]; then
                local current_mac
                current_mac=$(ip link show "$iface" | grep -oP 'link/ether \K[0-9a-fA-F:]+')

                if [[ "${original_mac,,}" == "${current_mac,,}" ]]; then
                    success "  $iface: $current_mac (matches backup)"
                else
                    warning "  $iface: Current=$current_mac, Backup=$original_mac (MISMATCH)"
                    info "  Run: sudo ip link set $iface down && sudo ip link set $iface address $original_mac && sudo ip link set $iface up"
                    mac_ok=false
                fi
            else
                info "  $iface: No backup MAC found (skipping)"
            fi
        done

        if $mac_ok; then
            success "All MACs match backup"
            return 0
        else
            warning "Some MACs don't match backup (see above)"
            return 1
        fi
    else
        warning "No backup found - cannot verify MACs"
        info "Current MACs are assumed correct"
        return 0
    fi
}

restart_networking() {
    print_step "7/7" "Restarting Network Services"

    local manager_order=()
    if [[ "$DEFAULT_MANAGER" == "NetworkManager" ]]; then
        manager_order=("NetworkManager" "systemd-networkd")
    else
        manager_order=("systemd-networkd" "NetworkManager")
    fi

    local manager
    for manager in "${manager_order[@]}"; do
        if ! systemctl list-unit-files "${manager}.service" 2>/dev/null | grep -q "^${manager}.service"; then
            continue
        fi

        if systemctl is-active "${manager}" &>/dev/null; then
            if sudo systemctl restart "${manager}" 2>/dev/null; then
                success "${manager} restarted"
                return 0
            else
                warning "${manager} restart failed"
            fi
        elif systemctl is-enabled "${manager}" &>/dev/null; then
            if sudo systemctl start "${manager}" 2>/dev/null; then
                success "${manager} started"
                return 0
            else
                warning "${manager} start failed"
            fi
        fi
    done

    warning "No network manager restarted (checked: ${manager_order[*]})"
    return 1
}

################################################################################
# Final Verification
################################################################################

final_verification() {
    print_header "FINAL VERIFICATION"

    local verify_errors=0

    # 1. Hostname check
    echo -e "${BOLD}Hostname:${NC}"
    local current_hostname
    current_hostname=$(hostname)
    local file_hostname
    file_hostname=$(cat /etc/hostname 2>/dev/null)
    local ctl_hostname
    ctl_hostname=$(hostnamectl hostname 2>/dev/null)

    if [[ "$current_hostname" == "$file_hostname" ]] && [[ "$current_hostname" == "$ctl_hostname" ]]; then
        success "All hostname sources match: $current_hostname"
    else
        error "Hostname mismatch! Running=$current_hostname, File=$file_hostname, Hostnamectl=$ctl_hostname"
        ((verify_errors++))
    fi

    # 2. goDark artifacts check
    echo -e "\n${BOLD}goDark Artifacts:${NC}"
    if [[ -f "/etc/systemd/resolved.conf.d/00-godark-no-llmnr.conf" ]]; then
        error "LLMNR config still exists"
        ((verify_errors++))
    else
        success "No LLMNR config found"
    fi

    # 3. Critical services check
    echo -e "\n${BOLD}Critical Services:${NC}"
    local services_to_check=()
    if [[ ${#BASELINE_EXISTS[@]} -gt 0 ]]; then
        for svc in "${!BASELINE_EXISTS[@]}"; do
            services_to_check+=("$svc")
        done
    else
        services_to_check=("systemd-networkd" "systemd-resolved" "NetworkManager")
    fi

    local svc
    for svc in "${services_to_check[@]}"; do
        local want_active="${BASELINE_ACTIVE[$svc]:-active}"
        if systemctl is-active "$svc" &>/dev/null; then
            if [[ "$want_active" == "active" ]]; then
                success "$svc: Running"
            else
                warning "$svc: Running (baseline expects stopped)"
            fi
        else
            if [[ "$want_active" == "active" ]]; then
                warning "$svc: Not running (baseline expects active)"
            else
                success "$svc: Stopped as expected"
            fi
        fi
    done

    # 4. Network connectivity check
    echo -e "\n${BOLD}Network Connectivity:${NC}"
    if ping -c 1 -W 2 8.8.8.8 &>/dev/null; then
        success "IP connectivity: OK (can reach 8.8.8.8)"
    else
        error "IP connectivity: FAILED"
        ((verify_errors++))
    fi

    if ping -c 1 -W 2 google.com &>/dev/null; then
        success "DNS resolution: OK (can resolve google.com)"
    else
        warning "DNS resolution: FAILED (may need DNS server config)"
    fi

    return $verify_errors
}

################################################################################
# Summary Report
################################################################################

print_summary() {
    print_header "RESTORATION SUMMARY"

    echo -e "${BOLD}Results:${NC}"
    echo -e "  ${GREEN}✓ Successes: $SUCCESS_COUNT${NC}"
    echo -e "  ${YELLOW}⚠ Warnings:  $WARNING_COUNT${NC}"
    echo -e "  ${RED}✗ Errors:    $ERROR_COUNT${NC}"
    echo ""

    if [[ $ERROR_COUNT -gt 0 ]]; then
        echo -e "${RED}${BOLD}❌ RESTORATION COMPLETED WITH ERRORS${NC}"
        echo ""
        echo -e "${BOLD}Errors encountered:${NC}"
        for err in "${ERRORS[@]}"; do
            echo -e "  ${RED}✗${NC} $err"
        done
        echo ""
        echo -e "${YELLOW}${BOLD}Recommended Actions:${NC}"
        echo "  1. Review errors above"
        echo "  2. Try manual fixes suggested in output"
        echo "  3. If issues persist, reboot:"
        echo "     ${CYAN}sudo reboot${NC}"
        echo ""
        return 1
    elif [[ $WARNING_COUNT -gt 0 ]]; then
        echo -e "${YELLOW}${BOLD}⚠ RESTORATION COMPLETED WITH WARNINGS${NC}"
        echo ""
        echo -e "${BOLD}Warnings (may be normal):${NC}"
        for warn in "${WARNINGS[@]}"; do
            echo -e "  ${YELLOW}⚠${NC} $warn"
        done
        echo ""
        echo -e "${GREEN}System should be functional. Review warnings if needed.${NC}"
        echo ""
        return 0
    else
        echo -e "${GREEN}${BOLD}✅ RESTORATION COMPLETED SUCCESSFULLY!${NC}"
        echo ""
        echo -e "${GREEN}All checks passed. Your system has been restored to original state.${NC}"
        echo ""
        return 0
    fi
}

################################################################################
# Main Execution
################################################################################

main() {
    print_header "goDark v2.0.0 - EMERGENCY FULL RESTORE"

    echo -e "${YELLOW}This script will restore your system to its original state.${NC}"
    echo -e "${YELLOW}It will undo all goDark modifications.${NC}"
    echo ""

    # Check if running as root or with sudo
    if [[ $EUID -ne 0 ]] && ! sudo -n true 2>/dev/null; then
        echo -e "${RED}This script requires sudo privileges.${NC}"
        echo "Please run with: sudo $0"
        exit 1
    fi

    load_baseline_state

    # Run restoration steps
    restore_hostname
    remove_llmnr_config
    restore_services
    flush_iptables
    remove_tc_rules
    restore_mac_addresses
    restart_networking

    # Final verification
    final_verification
    local verify_result=$?

    # Print summary
    print_summary
    local summary_result=$?

    # Exit with appropriate code
    if [[ $ERROR_COUNT -gt 0 ]] || [[ $verify_result -ne 0 ]]; then
        exit 1
    else
        exit 0
    fi
}

# Run main function
main "$@"
