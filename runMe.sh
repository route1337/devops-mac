#!/bin/bash
#
# Project:: macOS DevOps Configurator
#
# Copyright 2020, Route 1337, LLC, All Rights Reserved.
#
# Maintainers:
# - Matthew Ahrenstein: matthew@route1337.com
#
# Using MIT Licensed Code From:
# - "rtrouton": https://github.com/rtrouton
#
# See LICENSE
#

# Apple Silicon only
if [ "$(uname -m)" != "arm64" ]; then
	echo "ERROR: This script only supports Apple Silicon Macs!"
	exit 1
fi
BREW_BIN_PATH="/opt/homebrew/bin"
BREW_REPO="/opt/homebrew"
ConsoleUser="$( echo "show State:/Users/ConsoleUser" | scutil | awk '/Name :/ && ! /loginwindow/ { print $3 }' )"

echo "This script will configure macOS 26+ for DevOps."
echo "You will be prompted for your password during several steps!"
read -p "Press [ENTER] to install and configure this Mac for development use!"

### INSTALL XCODE ###
### Script from rtrouton ###
# Source: https://github.com/ryangball/rtrouton_scripts/blob/main/rtrouton_scripts/install_xcode_command_line_tools/install_xcode_command_line_tools.sh

# Installing the latest Xcode command line tools on 10.9.x or higher
ignoreBeta="true"	# Setting to true will ignore beta. However, setting to false does not guarantee a beta is available.
# Save current IFS state
OLDIFS=$IFS
IFS='.' read osvers_major osvers_minor osvers_dot_version <<< "$(/usr/bin/sw_vers -productVersion)"
# restore IFS to previous state
IFS=$OLDIFS
cmd_line_tools_temp_file="/tmp/.com.apple.dt.CommandLineTools.installondemand.in-progress"

if [[ ( ${osvers_major} -eq 10 && ${osvers_minor} -ge 9 ) || ( ${osvers_major} -ge 11 && ${osvers_minor} -ge 0 ) ]]; then

	# Create the placeholder file which is checked by the softwareupdate tool
	# before allowing the installation of the Xcode command line tools.

	touch "$cmd_line_tools_temp_file"

	# Identify the correct update in the Software Update feed with "Command Line Tools" in the name for the OS version in question.

	if [[ ( ${osvers_major} -eq 10 && ${osvers_minor} -ge 15 ) || ( ${osvers_major} -ge 11 && ${osvers_minor} -ge 0 ) ]]; then
	   cmd_line_tools=$(softwareupdate -l | awk '/\*\ Label: Command Line Tools/ { $1=$1;print }' | sed 's/^[[ \t]]*//;s/[[ \t]]*$//;s/*//' | cut -c 9-)
	elif [[ ( ${osvers_major} -eq 10 && ${osvers_minor} -gt 9 ) ]] && [[ ( ${osvers_major} -eq 10 && ${osvers_minor} -lt 15 ) ]]; then
	   cmd_line_tools=$(softwareupdate -l | awk '/\*\ Command Line Tools/ { $1=$1;print }' | grep "$osvers_minor" | sed 's/^[[ \t]]*//;s/[[ \t]]*$//;s/*//' | cut -c 2-)
	elif [[ ( ${osvers_major} -eq 10 && ${osvers_minor} -eq 9 ) ]]; then
	   cmd_line_tools=$(softwareupdate -l | awk '/\*\ Command Line Tools/ { $1=$1;print }' | grep "Mavericks" | sed 's/^[[ \t]]*//;s/[[ \t]]*$//;s/*//' | cut -c 2-)
	fi

	# Check to see if the softwareupdate tool has returned more than one Xcode
	# command line tool installation option. If it has, use the one with the
	# largest detected version number

	if (( $(grep -c . <<<"$cmd_line_tools") > 1 )); then
	   version_check=$(echo "$cmd_line_tools" | awk -F'-' '{print $2}' | sort -V | tail -n1)
	   newest_version=$(echo "$cmd_line_tools" | grep -F "Xcode-$version_check")
	   cmd_line_tools=$newest_version
	fi
	#Install the command line tools
	softwareupdate -i "$cmd_line_tools" --verbose
	# Remove the temp file
	if [[ -f "$cmd_line_tools_temp_file" ]]; then
	  rm "$cmd_line_tools_temp_file"
	fi
fi
### Script from rtrouton ###
### END INSTALL XCODE ###

### INSTALL HOMEBREW ###
if [[ -z "${ConsoleUser}" ]]; then
    echo "No console user is logged in. Exiting."
    exit 1
fi

# If full Xcode is installed and selected, git (and therefore Homebrew) refuses to run until
# Xcode's license is accepted. Accept it non-interactively and finish first-launch setup.
developer_dir="$(/usr/bin/xcode-select -p 2>/dev/null)"
if [[ "${developer_dir}" == *".app/Contents/Developer" ]]; then
    echo "Xcode is the active developer directory (${developer_dir}). Accepting the Xcode license..."
    /usr/bin/xcodebuild -license accept
    /usr/bin/xcodebuild -runFirstLaunch
fi

echo "Checking if Homebrew is installed..."
if [[ -x "${BREW_REPO}/bin/brew" && -d "${BREW_REPO}/.git" ]]; then
    echo "Homebrew already installed."
elif [[ -x "${BREW_REPO}/bin/brew" ]]; then
    # Old tarball-based installs aren't git checkouts, and current Homebrew refuses to run from them.
    # Convert in place to a checkout of main (Cellar etc. are git-ignored, so installed packages are kept).
    echo "Found a Homebrew install that is not a git checkout. Converting it to a git checkout of main..."
    /usr/sbin/chown "${ConsoleUser}" "${BREW_REPO}"
    for git_args in "init -q" \
                    "config remote.origin.url https://github.com/Homebrew/brew" \
                    "config remote.origin.fetch +refs/heads/*:refs/remotes/origin/*" \
                    "fetch --force --tags origin" \
                    "checkout -q -f -B main origin/main" \
                    "branch -q -u origin/main main"; do
        # shellcheck disable=SC2086
        if ! (set -f; cd /tmp/ && sudo -H -u "${ConsoleUser}" /usr/bin/git -C "${BREW_REPO}" ${git_args}); then
            echo "Failed to convert Homebrew (git ${git_args}). Exiting."
            exit 1
        fi
    done
else
    # Pre-create the prefix owned by the user so the official installer needs fewer sudo prompts
    echo "Installing Homebrew..."
    /bin/mkdir -p /opt/homebrew
    /usr/sbin/chown "${ConsoleUser}":admin /opt/homebrew
    /bin/chmod u+rwx,g+rwx /opt/homebrew
    /bin/mkdir -p "/Users/${ConsoleUser}/Library/Caches/Homebrew" /Library/Caches/Homebrew
    /usr/sbin/chown "${ConsoleUser}" "/Users/${ConsoleUser}/Library/Caches/Homebrew" /Library/Caches/Homebrew
    /bin/chmod g+rwx "/Users/${ConsoleUser}/Library/Caches/Homebrew" /Library/Caches/Homebrew

    # Official installer (Homebrew retired the master branch, so use HEAD)
    if ! brew_installer="$(/usr/bin/curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"; then
        echo "Failed to download the Homebrew installer. Exiting."
        exit 1
    fi
    if ! sudo -H -u "${ConsoleUser}" /bin/bash -c "${brew_installer}"; then
        echo "The Homebrew installer failed. Exiting."
        exit 1
    fi
fi

# Make sure brew works before moving on to Ansible
if ! sudo -H -iu "${ConsoleUser}" "${BREW_BIN_PATH}/brew" update </dev/null; then
    echo "brew update failed. Exiting."
    exit 1
fi
echo "Disabling Homebrew analytics..."
sudo -H -iu "${ConsoleUser}" "${BREW_BIN_PATH}/brew" analytics off </dev/null
### END INSTALL HOMEBREW ###

### INSTALL AND RUN ANSIBLE ###
echo "Checking if Ansible is installed..."
if test ! "$(sudo -u ${ConsoleUser} which ansible)"; then
    echo "Installing Ansible..."
    sudo -H -u ${ConsoleUser} ${BREW_BIN_PATH}/brew install ansible
else
    echo "Ansible already installed"
fi

echo "Deleting old versions of roles..."
rm -rf ansible/roles/ahrenstein* ansible/roles/route1337*
echo "Pulling new versions of dependency roles..."
sudo -H -u ${ConsoleUser} ${BREW_BIN_PATH}/ansible-galaxy install -r ansible/roles/requirements.yml -p ./ansible/roles
echo "Done."

echo "Running the Ansible playbook mac-devops.yml"
sudo -H -u ${ConsoleUser} ${BREW_BIN_PATH}/ansible-playbook -i ansible/local.inventory ansible/mac-devops.yml
###END INSTALL AND RUN ANSIBLE ###

### FINAL TWEAKS ###
echo "Searching for and installing any available macOS updates..."
softwareupdate -ia
### END FINAL TWEAKS ###

echo "This Mac is now ready for DevOps!"
