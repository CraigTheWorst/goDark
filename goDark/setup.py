#!/usr/bin/env python3
"""
Setup script for goDark - Network Stealth Operations Platform
"""

from setuptools import setup, find_packages
from pathlib import Path

# Read the version from the package
VERSION = "1.0.0"

# Read long description from README
readme_file = Path(__file__).parent / "README.md"
long_description = ""
if readme_file.exists():
    long_description = readme_file.read_text(encoding="utf-8")

setup(
    name="godark",
    version=VERSION,
    description="Network Stealth Operations Platform - Identity obfuscation and leak prevention",
    long_description=long_description,
    long_description_content_type="text/markdown",
    author="Constantine",
    author_email="",
    url="https://github.com/yourusername/goDark",
    packages=find_packages(),
    include_package_data=True,
    python_requires=">=3.8",
    install_requires=[
        "rich>=10.0.0",
        "psutil>=5.8.0",
        "netifaces>=0.11.0",
        "requests>=2.25.0",
        "PyYAML>=5.4.0",
    ],
    entry_points={
        "console_scripts": [
            "godark=godark.__main__:main",
        ],
    },
    classifiers=[
        "Development Status :: 4 - Beta",
        "Intended Audience :: Information Technology",
        "Intended Audience :: System Administrators",
        "Topic :: Security",
        "Topic :: System :: Networking",
        "Programming Language :: Python :: 3",
        "Programming Language :: Python :: 3.8",
        "Programming Language :: Python :: 3.9",
        "Programming Language :: Python :: 3.10",
        "Programming Language :: Python :: 3.11",
        "Operating System :: POSIX :: Linux",
    ],
    keywords="security privacy networking stealth anonymity",
    project_urls={
        "Bug Reports": "https://github.com/yourusername/goDark/issues",
        "Source": "https://github.com/yourusername/goDark",
    },
)
