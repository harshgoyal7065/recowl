#!/usr/bin/env bash
# Recowl Installer - Standalone installation script
# This script only handles installation, not the main functionality

# Exit immediately if a#!/usr/bin/env bash
# Recowl Installer - Standalone installation script
# This script only handles installation, not the main functionality

# Exit immediately if any command fails
set -e

# ============================================================================
# CONFIGURATION VARIABLES
# ============================================================================

# Version of Recowl to install
VERSION="1.0.0"

# Where to install the recowl command
# ~/.local/bin is the standard location for user-installed programs
INSTALL_DIR="$HOME/.local/bin"

# Name of the command users will type
SCRIPT_NAME="recowl"

# Where Recowl stores its data (saved commands, config, etc.)
DATA_DIR="$HOME/.recowl"

# URL where the main recowl script is hosted
# Change this to your actual GitHub repository URL
REPO_URL="https://raw.githubusercontent.com/yourusername/recowl/main/recowl.sh"

# ============================================================================
# COLOR CODES FOR PRETTY OUTPUT
# ============================================================================

# ANSI color codes to make terminal output more readable
RED='\033[0;31m'      # Red color for errors
GREEN='\033[0;32m'    # Green color for success messages
BLUE='\033[0;34m'     # Blue color for information
YELLOW='\033[1;33m'   # Yellow color for warnings
NC='\033[0m'          # No Color - resets color to default

# ============================================================================
# HELPER FUNCTIONS
# ============================================================================

# Function to check if required dependencies are installed
check_dependencies() {
    echo "Checking dependencies..."
    
    # Array to store missing dependencies
    # () creates an empty array in bash
    local missing_deps=()
    
    # Loop through required commands
    # curl: for downloading files from internet
    # jq: for parsing JSON (used for GitHub API)
    for cmd in curl jq; do
        # command -v checks if a command exists
        # &> /dev/null redirects all output to nowhere (silent check)
        # ! means "not" - so this checks if command does NOT exist
        if ! command -v $cmd &> /dev/null; then
            # Add missing command to array
            # += means "append to array"
            missing_deps+=($cmd)
        fi
    done
    
    # Check if any dependencies are missing
    # ${#array[@]} gets the length of an array
    # -gt means "greater than"
    if [ ${#missing_deps[@]} -gt 0 ]; then
        # Some dependencies are missing, show error
        echo -e "${RED}✗ Missing dependencies: ${missing_deps[*]}${NC}"
        echo -e "${YELLOW}Install with:${NC}"
        echo "  Debian/Ubuntu: sudo apt install ${missing_deps[*]}"
        echo "  macOS: brew install ${missing_deps[*]}"
        echo "  RedHat/CentOS: sudo yum install ${missing_deps[*]}"
        # Exit with error code 1
        exit 1
    fi
    
    # All dependencies found
    echo -e "${GREEN}✓ All dependencies found${NC}"
}

# Function to download the main recowl script
download_recowl() {
    echo "Downloading Recowl..."
    
    # Create installation directory if it doesn't exist
    # -p flag: create parent directories, don't error if exists
    mkdir -p "$INSTALL_DIR"
    
    # Download the main script using curl
    # -s: silent mode (no progress bar)
    # -S: show errors even in silent mode
    # -L: follow redirects (if URL redirects to another location)
    # -o: output file path
    curl -sSL "$REPO_URL" -o "$INSTALL_DIR/$SCRIPT_NAME"
    
    # Check if download was successful
    # $? contains the exit code of the last command
    # -ne means "not equal"
    if [ $? -ne 0 ]; then
        # Download failed
        echo -e "${RED}✗ Download failed${NC}"
        echo "Please check your internet connection and try again"
        exit 1
    fi
    
    echo -e "${GREEN}✓ Downloaded successfully${NC}"
}

# Function to copy local file if user has it already
install_local() {
    # ${BASH_SOURCE[0]} is the path to this script
    # We look for recowl.sh in the same directory
    local script_path="$(dirname "${BASH_SOURCE[0]}")/recowl.sh"
    
    # Check if recowl.sh exists in current directory
    # -f means "is a regular file"
    if [ -f "$script_path" ]; then
        echo "Found local recowl.sh, installing from local file..."
        mkdir -p "$INSTALL_DIR"
        # cp: copy command
        cp "$script_path" "$INSTALL_DIR/$SCRIPT_NAME"
        return 0
    fi
    
    # Local file not found, return error
    return 1
}

# Function to make the recowl command executable
make_executable() {
    # chmod: change mode (change permissions)
    # +x: add execute permission
    # This allows the file to be run as a command
    chmod +x "$INSTALL_DIR/$SCRIPT_NAME"
    echo -e "${GREEN}✓ Made recowl executable${NC}"
}

# Function to create data directory
setup_data_directory() {
    # Create directory where recowl will store data
    mkdir -p "$DATA_DIR"
    
    # Create initial commands file
    # This file will store all saved commands
    cat > "$DATA_DIR/commands.sh" <<EOF
#!/bin/bash
# Recowl Commands - Auto-generated
# This file contains all your saved dev setup commands
# Created: $(date)

EOF
    
    # Make the commands file executable
    chmod +x "$DATA_DIR/commands.sh"
    
    echo -e "${GREEN}✓ Created data directory at $DATA_DIR${NC}"
}

# Function to add installation directory to PATH
setup_path() {
    # Check if INSTALL_DIR is already in PATH
    # PATH is an environment variable containing directories to search for commands
    # [[ ]] is bash's enhanced test command
    # *":$INSTALL_DIR:"* checks if string contains :$INSTALL_DIR:
    # We add colons to avoid partial matches (e.g., /usr/local/bin matching /usr/local/bin2)
    if [[ ":$PATH:" != *":$INSTALL_DIR:"* ]]; then
        echo -e "${YELLOW}Adding $INSTALL_DIR to PATH...${NC}"
        
        # Detect which shell the user is using
        # Different shells use different config files
        # -n means "string is not empty"
        if [ -n "$BASH_VERSION" ]; then
            # User is using bash shell
            SHELL_RC="$HOME/.bashrc"
        elif [ -n "$ZSH_VERSION" ]; then
            # User is using zsh shell
            SHELL_RC="$HOME/.zshrc"
        else
            # Unknown shell, use generic .profile
            SHELL_RC="$HOME/.profile"
        fi
        
        # Add PATH export to shell configuration file
        # >> means "append" (don't overwrite existing content)
        echo "" >> "$SHELL_RC"
        echo "# Recowl - Added by installer on $(date)" >> "$SHELL_RC"
        # Single quotes prevent variable expansion NOW
        # The $HOME will be expanded when the shell loads the config
        echo "export PATH=\"$INSTALL_DIR:\$PATH\"" >> "$SHELL_RC"
        
        echo -e "${GREEN}✓ Added to PATH in $SHELL_RC${NC}"
        echo ""
        echo -e "${YELLOW}⚠  IMPORTANT: Run one of these commands:${NC}"
        echo "   source $SHELL_RC"
        echo "   OR restart your terminal"
    else
        # INSTALL_DIR is already in PATH
        echo -e "${GREEN}✓ $INSTALL_DIR already in PATH${NC}"
    fi
}

# Function to display completion message
show_completion_message() {
    echo ""
    echo -e "${GREEN}✅ Installation complete!${NC}"
    echo ""
    echo -e "${BLUE}Next steps:${NC}"
    echo "  1. Reload your shell:"
    echo "     source ~/.bashrc   (or restart terminal)"
    echo ""
    echo "  2. Test the installation:"
    echo "     recowl --version"
    echo ""
    echo "  3. Get started:"
    echo "     recowl --help"
    echo ""
    echo -e "${BLUE}Data location:${NC} $DATA_DIR"
}

# ============================================================================
# MAIN INSTALLATION PROCESS
# ============================================================================

# Main function that orchestrates the installation
main() {
    # Print banner
    echo -e "${BLUE}╔════════════════════════════════════════╗${NC}"
    echo -e "${BLUE}║   Recowl Installer v${VERSION}              ║${NC}"
    echo -e "${BLUE}║   Development Setup Recovery Tool      ║${NC}"
    echo -e "${BLUE}╔════════════════════════════════════════╗${NC}"
    echo ""
    
    # Step 1: Check if required programs are installed
    check_dependencies
    echo ""
    
    # Step 2: Try to install from local file first, fallback to download
    if ! install_local; then
        # Local file not found, download from internet
        download_recowl
    fi
    echo ""
    
    # Step 3: Make the script executable
    make_executable
    echo ""
    
    # Step 4: Create data directory structure
    setup_data_directory
    echo ""
    
    # Step 5: Add to PATH so user can run 'recowl' from anywhere
    setup_path
    echo ""
    
    # Step 6: Show completion message with next steps
    show_completion_message
}

# ============================================================================
# SCRIPT ENTRY POINT
# ============================================================================

# Call the main function to start installation
# This is the actual start of the script execution
main
