macOS DevOps Configurator: Changelog
====================================
A list of all the changes made to this repo and the code it contains

Version 0.4.0
-------------

1. Install Homebrew from the official installer's `HEAD` URL, since Homebrew retired the `master` branch the script was using
2. Remove Intel support (Apple has deprecated Intel Macs); the script now exits on non-Apple Silicon Macs
3. Convert old tarball-based Homebrew installs to a git checkout of `main`, since current Homebrew refuses to run from them
4. Accept the Xcode license when full Xcode is installed, since `git` and `brew` refuse to run until it is accepted
5. Stop before running Ansible if Homebrew fails to install or update

Version 0.3.3
-------------

1. Fix for Sequoia Xcode CLI tools installation

Version 0.3.2
-------------

1. Documentation updates regarding minimum macOS version

Version 0.3.1
-------------

1. Fixing some architecture detection

Version 0.3.0
-------------

1. Fixing Xcode installation functions
2. Fixing ConsoleUser detection logic

Version 0.2.0
-------------

1. Apple Silicon support

Version 0.1.4
-------------

1. Minor changes to documentation regarding the Ansible role
2. Removed temporary collections pull now that Ansible works with hyphenated brews again

Version 0.1.3
-------------

1. Minor changes to this repo to make it work with Big Sur (Intel)

Version 0.1.2
-------------

1. The Ansible roles have been replaced with a [single external role](https://galaxy.ansible.com/ahrenstein/mac_setup)

Version 0.1.1
-------------

1. Remove Russian language stuff for now
2. The `master` branch is now called `main`

Version 0.1.0
------------

1. Initial Release of repository

Changes:

1. Initial release

Return to [README](README.md)
