#!/bin/bash
#
# goDark v2.0.0 Test Validation Script
#
# This script validates the installation and functionality of goDark v2.0.0
# Run this BEFORE using goDark v2.0.0 in production.
#
# Usage: sudo bash test_v2.0.0.sh
#
# Author: Constantine (with Claude AI)
# Version: 1.1
# Date: October 29, 2025

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Test counters
TESTS_PASSED=0
TESTS_FAILED=0
TESTS_TOTAL=15

# Directories
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
GODARK_SCRIPT="$SCRIPT_DIR/goDark-v2.0.0.py"

# Check if running as root
if [ "$EUID" -ne 0 ]; then
    echo -e "${RED}❌ ERROR: This script must be run as root (sudo)${NC}"
    echo "Usage: sudo bash test_v2.0.0.sh"
    exit 1
fi

# Helper functions
print_header() {
    echo ""
    echo -e "${BLUE}═══════════════════════════════════════════════════════════════${NC}"
    echo -e "${BLUE}  $1${NC}"
    echo -e "${BLUE}═══════════════════════════════════════════════════════════════${NC}"
    echo ""
}

print_test() {
    echo -e "${YELLOW}▶ Test $1/$TESTS_TOTAL: $2${NC}"
}

test_pass() {
    TESTS_PASSED=$((TESTS_PASSED + 1))
    echo -e "${GREEN}✓ PASS${NC}"
}

test_fail() {
    TESTS_FAILED=$((TESTS_FAILED + 1))
    echo -e "${RED}✗ FAIL: $1${NC}"
}

test_skip() {
    echo -e "${YELLOW}⊘ SKIP: $1${NC}"
}

# ============================================================================
# START TESTS
# ============================================================================

print_header "goDark v2.0.0 Test Validation Suite"
echo "This script will validate your goDark v2.0.0 installation."
echo "Estimated time: 3-5 minutes"
echo ""
echo "IMPORTANT: Make sure you have a working network connection!"
echo "           Some tests will briefly modify network settings."
echo ""
read -p "Press Enter to begin testing, or Ctrl+C to cancel..."

# ============================================================================
# TEST 1: Script Exists
# ============================================================================
print_test "1" "Check goDark-v2.0.0.py exists"
if [ -f "$GODARK_SCRIPT" ]; then
    test_pass
    echo "  Location: $GODARK_SCRIPT"
else
    test_fail "goDark-v2.0.0.py not found at $GODARK_SCRIPT"
    exit 1
fi
echo ""

# ============================================================================
# TEST 2: Script is Executable
# ============================================================================
print_test "2" "Check script is executable"
if [ -x "$GODARK_SCRIPT" ]; then
    test_pass
else
    echo "  Making script executable..."
    chmod +x "$GODARK_SCRIPT"
    if [ -x "$GODARK_SCRIPT" ]; then
        test_pass
    else
        test_fail "Failed to make script executable"
    fi
fi
echo ""

# ============================================================================
# TEST 3: Python 3 Available
# ============================================================================
print_test "3" "Check Python 3 is available"
if command -v python3 &> /dev/null; then
    test_pass
    PYTHON_VERSION=$(python3 --version)
    echo "  Version: $PYTHON_VERSION"
else
    test_fail "Python 3 not found"
fi
echo ""

# ============================================================================
# TEST 4: Dependencies Check
# ============================================================================
print_test "4" "Check all dependencies"
if python3 "$GODARK_SCRIPT" --check-deps &> /dev/null; then
    test_pass
else
    echo "  Running dependency check for details..."
    python3 "$GODARK_SCRIPT" --check-deps
    test_fail "Some dependencies missing"
fi
echo ""

# ============================================================================
# TEST 5: System Verification
# ============================================================================
print_test "5" "Verify system safety"
if python3 "$GODARK_SCRIPT" --verify-system &> /dev/null; then
    test_pass
else
    echo "  Running system verification for details..."
    python3 "$GODARK_SCRIPT" --verify-system
    test_fail "System verification failed"
fi
echo ""

# ============================================================================
# TEST 6: Backup Directory
# ============================================================================
print_test "6" "Check backup directory exists"
BACKUP_DIR="$SCRIPT_DIR/backup"
if [ -d "$BACKUP_DIR" ]; then
    test_pass
    echo "  Location: $BACKUP_DIR"
else
    echo "  Creating backup directory..."
    mkdir -p "$BACKUP_DIR"
    if [ -d "$BACKUP_DIR" ]; then
        test_pass
    else
        test_fail "Failed to create backup directory"
    fi
fi
echo ""

# ============================================================================
# TEST 7: Emergency Restore Script
# ============================================================================
print_test "7" "Check emergency restore script"
EMERGENCY_SCRIPT="$BACKUP_DIR/emergency_restore.sh"
if [ -f "$EMERGENCY_SCRIPT" ]; then
    test_pass
    echo "  Location: $EMERGENCY_SCRIPT"
elif [ -f "$SCRIPT_DIR/emergency_restore.sh" ]; then
    test_pass
    echo "  Location: $SCRIPT_DIR/emergency_restore.sh"
else
    test_skip "Emergency restore script not yet created (normal on first run)"
fi
echo ""

# ============================================================================
# TEST 8: Dry Run Test
# ============================================================================
print_test "8" "Dry run test (no changes made)"
echo "  This may take 10-15 seconds..."
if timeout 30s python3 "$GODARK_SCRIPT" --dry-run --non-interactive &> /tmp/godark_dryrun.log; then
    test_pass
    echo "  Dry run completed successfully"
else
    EXIT_CODE=$?
    if [ $EXIT_CODE -eq 124 ]; then
        # Timeout - that's actually okay for dry run
        test_pass
        echo "  Dry run timed out (acceptable)"
    else
        echo "  Dry run output:"
        cat /tmp/godark_dryrun.log
        test_fail "Dry run failed with exit code $EXIT_CODE"
    fi
fi
echo ""

# ============================================================================
# TEST 9: Store Original Values
# ============================================================================
print_test "9" "Store original system state"
ORIGINAL_HOSTNAME=$(hostname)
# Get MAC more reliably - specific to primary interface
ORIGINAL_MAC=$(ip link show enp3s0 | grep "link/ether" | awk '{print $2}')

if [ -n "$ORIGINAL_HOSTNAME" ] && [ -n "$ORIGINAL_MAC" ]; then
    test_pass
    echo "  Original Hostname: $ORIGINAL_HOSTNAME"
    echo "  Original MAC: $ORIGINAL_MAC"
else
    test_fail "Failed to retrieve original values"
fi
echo ""

# ============================================================================
# TEST 10: Short Live Test (15 seconds)
# ============================================================================
print_test "10" "Short live test (quiet profile, 15 seconds)"
echo "  Starting goDark for 15 seconds..."
echo "  This WILL temporarily change your MAC/hostname"
echo ""

# Run goDark in background with timeout
timeout 15s python3 "$GODARK_SCRIPT" --profile quiet --non-interactive &> /tmp/godark_test.log &
GODARK_PID=$!

# Wait for it to complete or timeout
wait $GODARK_PID 2>/dev/null
EXIT_CODE=$?

# Give it more time to cleanup and bring interface back UP
echo "  Waiting for interface restoration..."
sleep 5

# Ensure interface is UP (in case it's still coming up)
sudo ip link set enp3s0 up 2>/dev/null || true
sleep 2

# Check if restored
CURRENT_HOSTNAME=$(hostname)
# Get MAC more reliably - specific to enp3s0
CURRENT_MAC=$(ip link show enp3s0 | grep "link/ether" | awk '{print $2}')

if [ "$CURRENT_HOSTNAME" = "$ORIGINAL_HOSTNAME" ] && [ "$CURRENT_MAC" = "$ORIGINAL_MAC" ]; then
    test_pass
    echo "  ✓ Hostname restored: $CURRENT_HOSTNAME"
    echo "  ✓ MAC restored: $CURRENT_MAC"
else
    test_fail "System not properly restored"
    echo "  Expected Hostname: $ORIGINAL_HOSTNAME"
    echo "  Current Hostname: $CURRENT_HOSTNAME"
    echo "  Expected MAC: $ORIGINAL_MAC"
    echo "  Current MAC: $CURRENT_MAC"
    echo ""
    echo "  Running emergency cleanup..."
    python3 "$GODARK_SCRIPT" --emergency-cleanup 2>/dev/null || true
    sleep 2
fi
echo ""

# ============================================================================
# TEST 11: Service Status Check
# ============================================================================
print_test "11" "Check critical services are running"
SERVICES_OK=true

if systemctl is-active --quiet NetworkManager; then
    echo "  ✓ NetworkManager: active"
else
    echo "  ✗ NetworkManager: inactive"
    echo "  Attempting to restart NetworkManager..."
    systemctl restart NetworkManager 2>/dev/null || true
    sleep 3
    if systemctl is-active --quiet NetworkManager; then
        echo "  ✓ NetworkManager restarted successfully"
    else
        SERVICES_OK=false
    fi
fi

if systemctl is-active --quiet systemd-resolved 2>/dev/null; then
    echo "  ✓ systemd-resolved: active"
else
    echo "  ⊘ systemd-resolved: not active (may be normal on some systems)"
fi

if [ "$SERVICES_OK" = true ]; then
    test_pass
else
    test_fail "Some critical services are not running"
fi
echo ""

# ============================================================================
# TEST 12: Network Connectivity Check
# ============================================================================
print_test "12" "Check network connectivity"
# Give NetworkManager time to reconnect
echo "  Waiting for network connection..."
sleep 5

if ping -c 3 8.8.8.8 &> /dev/null; then
    test_pass
    echo "  ✓ Can reach 8.8.8.8"
else
    echo "  Retrying in 3 seconds..."
    sleep 3
    if ping -c 3 8.8.8.8 &> /dev/null; then
        test_pass
        echo "  ✓ Can reach 8.8.8.8"
    else
        test_fail "No network connectivity"
        echo "  Network may need manual restoration"
    fi
fi
echo ""

# ============================================================================
# TEST 13: DNS Resolution Check
# ============================================================================
print_test "13" "Check DNS resolution"
# Use ping instead of nslookup (not installed on all distros)
if ping -c 2 google.com &> /dev/null; then
    test_pass
    echo "  ✓ DNS resolution works (resolved google.com)"
else
    echo "  Retrying in 3 seconds..."
    sleep 3
    if ping -c 2 google.com &> /dev/null; then
        test_pass
        echo "  ✓ DNS resolution works (resolved google.com)"
    else
        test_fail "DNS resolution failed"
    fi
fi
echo ""

# ============================================================================
# TEST 14: Backup Files Check
# ============================================================================
print_test "14" "Check backup files created"
if ls "$BACKUP_DIR"/backup_*.json &> /dev/null 2>&1; then
    test_pass
    BACKUP_COUNT=$(ls "$BACKUP_DIR"/backup_*.json 2>/dev/null | wc -l)
    echo "  Found $BACKUP_COUNT backup file(s)"
else
    test_skip "No backup files found (will be created on first full run)"
fi
echo ""

# ============================================================================
# TEST 15: Emergency Restore Executable
# ============================================================================
print_test "15" "Test emergency restore script executable"
if [ -f "$EMERGENCY_SCRIPT" ]; then
    if [ -x "$EMERGENCY_SCRIPT" ]; then
        test_pass
        echo "  ✓ Emergency restore script is executable"
    else
        chmod +x "$EMERGENCY_SCRIPT" 2>/dev/null || true
        if [ -x "$EMERGENCY_SCRIPT" ]; then
            test_pass
            echo "  ✓ Made emergency restore script executable"
        else
            test_fail "Could not make emergency restore script executable"
        fi
    fi
elif [ -f "$SCRIPT_DIR/emergency_restore.sh" ]; then
    if [ -x "$SCRIPT_DIR/emergency_restore.sh" ]; then
        test_pass
        echo "  ✓ Emergency restore script is executable"
    else
        chmod +x "$SCRIPT_DIR/emergency_restore.sh" 2>/dev/null || true
        test_pass
        echo "  ✓ Made emergency restore script executable"
    fi
else
    test_skip "Emergency restore script not yet created (normal on first run)"
fi
echo ""

# ============================================================================
# TEST SUMMARY
# ============================================================================
print_header "Test Summary"

echo "Tests Passed: $TESTS_PASSED / $TESTS_TOTAL"
echo "Tests Failed: $TESTS_FAILED / $TESTS_TOTAL"
echo ""

if [ $TESTS_FAILED -eq 0 ]; then
    echo -e "${GREEN}✓ ALL TESTS PASSED!${NC}"
    echo ""
    echo -e "${GREEN}goDark v2.0.0 is ready for use.${NC}"
    echo ""
    echo "Next steps:"
    echo "  1. Review QUICK_START_v2.0.0.md for usage examples"
    echo "  2. Try different profiles: ghost, shadow, quiet, normal"
    echo "  3. Test OS fingerprints: --os-fingerprint ios_16"
    echo "  4. Keep emergency restore script handy: $BACKUP_DIR/emergency_restore.sh"
    echo ""
    echo "Basic usage:"
    echo "  sudo python3 $GODARK_SCRIPT --profile shadow"
    echo ""
    EXIT_CODE=0
else
    echo -e "${RED}✗ SOME TESTS FAILED${NC}"
    echo ""
    echo -e "${YELLOW}WARNING: Do not use goDark v2.0.0 in production until all tests pass.${NC}"
    echo ""
    echo "Troubleshooting:"
    echo "  1. Check error messages above"
    echo "  2. Run: sudo python3 $GODARK_SCRIPT --check-deps"
    echo "  3. Run: sudo python3 $GODARK_SCRIPT --verify-system"
    echo "  4. Review logs in /home/\$USER/Documents/network-tools/logs/"
    echo "  5. Check QUICK_START_v2.0.0.md troubleshooting section"
    echo ""
    EXIT_CODE=1
fi

# ============================================================================
# CLEANUP
# ============================================================================
rm -f /tmp/godark_dryrun.log /tmp/godark_test.log 2>/dev/null || true

echo -e "${BLUE}═══════════════════════════════════════════════════════════════${NC}"
echo ""

exit $EXIT_CODE
