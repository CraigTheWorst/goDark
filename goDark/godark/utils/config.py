"""
goDark configuration and path management.
"""
import os
from pathlib import Path

# Get the package root directory (parent of godark/)
PACKAGE_ROOT = Path(__file__).parent.parent.parent

# Data directories
DATA_DIR = PACKAGE_ROOT / "data"
BACKUP_DIR = DATA_DIR / "backups"
LOGS_DIR = DATA_DIR / "logs"

# Create directories
for dir_path in [DATA_DIR, BACKUP_DIR, LOGS_DIR]:
    dir_path.mkdir(parents=True, exist_ok=True)
    try:
        os.chmod(dir_path, 0o700)
    except:
        pass

# Convert to strings for compatibility
DATA_DIR_STR = str(DATA_DIR)
BACKUP_DIR_STR = str(BACKUP_DIR)
LOGS_DIR_STR = str(LOGS_DIR)
