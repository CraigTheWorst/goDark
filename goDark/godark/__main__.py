#!/usr/bin/env python3
"""
goDark - Network Stealth Operations Platform
Entry point for running as a module: python3 -m godark
"""

def main():
    """Main entry point for goDark."""
    from godark._godark_main import main as _main
    import sys
    return _main()

if __name__ == "__main__":
    import sys
    sys.exit(main())
