#!/usr/bin/env bash
# Recowl - Development Setup Recovery Tool
# Main script containing all functionality

# Exit immediately if any command fails (safer scripting)
set -e

VERSION="1.0.0"

# ============================================================================
# CONFIGURATION AND PATHS
# ============================================================================

# Directory where Recowl stores all its data
SCRIPT_DIR="$HOME/.recowl"

# File that contains all saved commands
COMMANDS_FILE="$SCRIPT_DIR/commands.sh"

# File that stores GitHub token and gist ID
CONFIG_FILE="$SCRIPT_DIR/config"

# File that stores timestamp of last upload
LAST_UPLOAD_FILE="$SCRIPT_DIR/last_upload"

# File where automatic backup logs are written
LOG_FILE="$SCRIPT_DIR/upload.log"

# ============================================================================
# COLOR CODES FOR TERMINAL OUTPUT
# ============================================================================

# ANSI escape codes for colored terminal output
# These make the output more readable and user-friendly
GREEN='\033[0;32m'    # Success messages
BLUE='\033[0;34m'     # Information messages
RED='\033[0;31m'      # Error messages
YELLOW='\033[1;33m'   # Warning messages
NC='\033[0m'          # No Color - resets to default

# ============================================================================
# INITIALIZATION FUNCTION
# ============================================================================

# Initialize Recowl's directory structure and files
# This runs every time recowl is called to ensure setup is correct
init_recowl() {
    # Check if the Recowl directory exists
    # -d means "is a directory"
    if [ ! -d "$SCRIPT_DIR" ]; then
        # -p flag creates parent directories if needed
        mkdir -p "$SCRIPT_DIR"

        # Create the commands file with a proper bash shebang
        # > creates/overwrites the file
        echo "#!/bin/bash" > "$COMMANDS_FILE"

        # Add header comment to commands file
        # >> appends to the file
        echo "# Recowl Commands - Auto-generated" >> "$COMMANDS_FILE"

        # Add creation timestamp
        # $(date) executes the date command and inserts its output
        echo "# Created: $(date)" >> "$COMMANDS_FILE"

        echo "" >> "$COMMANDS_FILE"

        # Make commands file executable
        chmod +x "$COMMANDS_FILE"

        # Inform user that initialization happened
        # -e flag allows echo to interpret escape sequences like \n and color codes
        echo -e "${GREEN}✓ Initialized Recowl directory at $SCRIPT_DIR${NC}"
    fi
}

# ============================================================================
# HELP AND DOCUMENTATION
# ============================================================================

# Display comprehensive help message
# Shows all available commands and examples
show_help() {
    # cat <<EOF creates a "here document" - multi-line string
    # Everything until EOF is treated as the content
    echo -e "${YELLOW}╔════════════════════════════════════════════════════════╗${NC}"
    echo -e "${YELLOW}║       Recowl - Development Setup Recovery Tool         ║${NC}"
    echo -e "${YELLOW}║  Save commands. Upload to cloud. Restore anywhere.     ║${NC}"
    echo -e "${YELLOW}╚════════════════════════════════════════════════════════╝${NC}"
    echo ""
    echo -e "${GREEN}USAGE:${NC}"
    echo "  recowl <command>              Save and execute a command"
    echo "  recowl --list                 List all saved commands"
    echo "  recowl --run [file]           Run saved commands (optionally from file)"
    echo "  recowl --upload               Upload commands to GitHub Gist (PRIVATE)"
    echo "  recowl --download <gist_id>   Download commands from GitHub Gist"
    echo "  recowl --clear                Clear all saved commands"
    echo "  recowl --config               Configure GitHub token"
    echo "  recowl --setup-auto           Setup automatic backups (2x daily)"
    echo "  recowl --disable-auto         Disable automatic backups"
    echo "  recowl --status               Show backup status"
    echo "  recowl --help                 Show this help message"
    echo ""
    echo -e "${GREEN}EXAMPLES:${NC}"
    echo "  # Save commands as you use them"
    echo "  recowl git clone https://github.com/user/repo"
    echo "  recowl sudo apt install nodejs npm"
    echo "  recowl npm install -g yarn typescript"
    echo ""
    echo "  # View what you've saved"
    echo "  recowl --list"
    echo ""
    echo "  # Run saved commands"
    echo "  recowl --run                           # Run default saved commands"
    echo "  recowl --run ~/my-setup.sh             # Run from custom file"
    echo ""
    echo "  # Upload to cloud for backup (PRIVATE GIST)"
    echo "  recowl --upload"
    echo ""
    echo "  # On a new machine, download and restore"
    echo "  recowl --download abc123xyz"
    echo "  recowl --run"
    echo ""
    echo -e "${GREEN}WORKFLOW:${NC}"
    echo "  1. Configure GitHub: recowl --config"
    echo "  2. Use recowl prefix for important commands"
    echo "  3. Setup auto-backup: recowl --setup-auto"
    echo "  4. On new machine: recowl --download <id> && recowl --run"
}

# ============================================================================
# COMMAND MANAGEMENT FUNCTIONS
# ============================================================================

# Save a command to the commands file and execute it
save_command() {
    # local keyword makes variable only exist within this function
    # $* combines all arguments into a single string
    local cmd="$*"

    # Execute the command first
    echo -e "${BLUE}Executing:${NC} $cmd"
    eval "$cmd"
    local exit_code=$?

    # Only save if command executed successfully
    if [ $exit_code -eq 0 ]; then
        # Append the command to our commands file
        # >> means append (don't overwrite)
        echo "$cmd" >> "$COMMANDS_FILE"

        # Show confirmation to user
        echo -e "${GREEN}✓ Saved command:${NC} $cmd"

        # Count total non-comment, non-empty lines in file
        # grep -c counts lines
        # "^[^#]" matches lines that don't start with #
        # The complicated part with grep -v "^$" removes empty lines
        echo -e "${BLUE}  Total commands: $(grep -c "^[^#]" "$COMMANDS_FILE" | grep -v "^$")${NC}"
    else
        echo -e "${RED}✗ Command failed (exit code: $exit_code), not saved${NC}"
        return $exit_code
    fi
}

# List all saved commands with line numbers
list_commands() {
    # Check if commands file exists
    # -f means "is a regular file"
    # ! means "not"
    if [ ! -f "$COMMANDS_FILE" ]; then
        echo -e "${YELLOW}No commands saved yet${NC}"
        # return exits from the function (not the whole script)
        return
    fi

    echo -e "${BLUE}Saved Commands:${NC}"
    echo "----------------------------------------"

    # Display commands without comments or empty lines, numbered
    # grep -v "^#" excludes lines starting with #
    # grep -v "^$" excludes empty lines
    # nl numbers the lines
    # -w2 sets width to 2 characters for numbers
    # -s". " sets separator to ". " (e.g., "1. command")
    grep -v "^#" "$COMMANDS_FILE" | grep -v "^$" | nl -w2 -s". "

    echo "----------------------------------------"
}

# Execute all saved commands
# Can optionally take a file path to run commands from a different file
run_commands() {
    # Check if user provided a custom file path
    # $1 is the first parameter to this function
    local file_to_run="$1"

    # If no parameter provided, use default commands file
    if [ -z "$file_to_run" ]; then
        file_to_run="$COMMANDS_FILE"
    fi

    # Check if the file exists
    if [ ! -f "$file_to_run" ]; then
        echo -e "${YELLOW}File not found: $file_to_run${NC}"
        return
    fi

    echo -e "${BLUE}Running commands from: $file_to_run${NC}"
    echo "----------------------------------------"

    # Execute the commands file as a bash script
    # This runs all commands in sequence
    bash "$file_to_run"

    echo "----------------------------------------"
    echo -e "${GREEN}✓ Finished running commands${NC}"
}

# Clear all saved commands after user confirmation
clear_commands() {
    # Ask user for confirmation
    # -p flag displays prompt
    read -p "Are you sure you want to clear all saved commands? (y/N): " confirm

    # Check if user typed 'y' or 'Y'
    # [yY] matches either lowercase y or uppercase Y
    if [[ $confirm == [yY] ]]; then
        # User confirmed, reinitialize the commands file
        echo "#!/bin/bash" > "$COMMANDS_FILE"
        echo "# Recowl Commands - Auto-generated" >> "$COMMANDS_FILE"
        echo "# Created: $(date)" >> "$COMMANDS_FILE"
        echo "" >> "$COMMANDS_FILE"

        echo -e "${GREEN}✓ Cleared all commands${NC}"
    else
        # User didn't confirm, cancel operation
        echo -e "${YELLOW}Cancelled${NC}"
    fi
}

# ============================================================================
# GITHUB GIST INTEGRATION
# ============================================================================

# Configure GitHub Personal Access Token
configure_github() {
    echo -e "${BLUE}GitHub Gist Configuration${NC}"
    echo "To upload/download commands, you need a GitHub Personal Access Token"
    echo "Create one at: https://github.com/settings/tokens"
    echo "Required scope: 'gist'"
    echo ""

    # Read token from user input (hidden like a password)
    # -s flag hides the input (silent mode)
    # -p displays prompt
    read -s -p "Enter your GitHub token: " token
    echo ""  # Add newline after hidden input

    # Check if token was provided
    # -n means "string is not empty"
    if [ -n "$token" ]; then
        # Save token to config file with proper quoting
        # Use printf to avoid issues with special characters
        printf 'GITHUB_TOKEN="%s"\n' "$token" > "$CONFIG_FILE"

        # Set restrictive permissions on config file (security)
        # 600 means: owner can read/write, others can't access
        chmod 600 "$CONFIG_FILE"

        echo -e "${GREEN}✓ GitHub token saved${NC}"
        echo ""

        # Ask if user wants to setup automatic backups
        echo -e "${YELLOW}Would you like to setup automatic backups (2x daily)? (y/N):${NC}"
        read -p "" setup_auto

        # If user says yes, run setup function
        if [[ $setup_auto == [yY] ]]; then
            setup_automatic_backup
        fi
    else
        # No token provided
        echo -e "${RED}✗ No token provided${NC}"
    fi
}

# Upload commands to GitHub Gist
# Can run in silent mode for automatic backups
upload_to_gist() {
    # First parameter determines if we show output
    # Silent mode is used for automatic backups
    local silent_mode="$1"

    # Check if config file exists (contains GitHub token)
    if [ ! -f "$CONFIG_FILE" ]; then
        # Only show error if not in silent mode
        # [ condition ] && command means "if condition true, run command"
        [ "$silent_mode" != "silent" ] && echo -e "${RED}✗ GitHub token not configured. Run: recowl --config${NC}"
        return 1
    fi

    # Load the GitHub token from config file
    # source executes the file in current shell, making variables available
    source "$CONFIG_FILE"

    # Verify token was loaded
    # -z means "string is empty"
    if [ -z "$GITHUB_TOKEN" ]; then
        [ "$silent_mode" != "silent" ] && echo -e "${RED}✗ Invalid configuration. Run: recowl --config${NC}"
        return 1
    fi

    [ "$silent_mode" != "silent" ] && echo -e "${BLUE}Uploading to GitHub Gist...${NC}"

    # Convert commands file to JSON-safe string
    # jq -Rs reads file as raw string and encodes it for JSON
    local content=$(cat "$COMMANDS_FILE" | jq -Rs .)

    # Check if we already have a gist ID (for updates vs new gist)
    local gist_id=""
    if [ -f "$CONFIG_FILE" ]; then
        # Extract GIST_ID from config file
        # grep finds the line, cut extracts value after =
        gist_id=$(grep "GIST_ID=" "$CONFIG_FILE" | cut -d'=' -f2)
    fi

    # Decide whether to update existing gist or create new one
    if [ -n "$gist_id" ] && [ "$gist_id" != "" ]; then
        # We have a gist ID, update existing gist

        # Create JSON payload for PATCH request
        # <<EOF creates multi-line string
        # This is the format GitHub API expects
        # Create JSON payload for PATCH request
        # Note: We don't include "public" field in updates, it keeps existing setting
        local json_payload=$(cat <<EOF
{
  "description": "Recowl Commands - Updated $(date)",
  "files": {
    "recowl_commands.sh": {
      "content": $content
    }
  }
}
EOF
)

        # Send PATCH request to update gist
        # -s: silent (no progress bar)
        # -X PATCH: use PATCH HTTP method
        # -H: add header
        # -d: request body (data)
        local response=$(curl -s -X PATCH \
            -H "Authorization: token $GITHUB_TOKEN" \
            -H "Content-Type: application/json" \
            -d "$json_payload" \
            https://api.github.com/gists/$gist_id)
    else
        # No gist ID, create new gist

        # Create JSON payload for POST request
        # IMPORTANT: "public": false ensures gist is PRIVATE (not searchable)
        # This protects sensitive company information
        local json_payload=$(cat <<EOF
{
  "description": "Recowl Commands - $(date)",
  "public": false,
  "files": {
    "recowl_commands.sh": {
      "content": $content
    }
  }
}
EOF
)

        # Send POST request to create new gist
        local response=$(curl -s -X POST \
            -H "Authorization: token $GITHUB_TOKEN" \
            -H "Content-Type: application/json" \
            -d "$json_payload" \
            https://api.github.com/gists)
    fi

    # Extract gist ID and URL from response
    # jq -r extracts value without quotes
    # .id and .html_url are JSON path expressions
    local new_gist_id=$(echo "$response" | jq -r '.id')
    local gist_url=$(echo "$response" | jq -r '.html_url')

    # Check if upload was successful
    # "null" means the field didn't exist (error occurred)
    if [ "$new_gist_id" != "null" ] && [ -n "$new_gist_id" ]; then
        # Upload succeeded

        # Save gist ID for future updates (only if this was first upload)
        if [ -z "$gist_id" ]; then
            echo "GIST_ID=$new_gist_id" >> "$CONFIG_FILE"
        fi

        # Record upload timestamp
        # date +%s gives Unix timestamp (seconds since 1970)
        date +%s > "$LAST_UPLOAD_FILE"

        # Show success message (if not silent)
        if [ "$silent_mode" != "silent" ]; then
            echo -e "${GREEN}✓ Uploaded successfully!${NC}"
            echo -e "${BLUE}Gist ID:${NC} $new_gist_id"
            echo -e "${BLUE}URL:${NC} $gist_url"
            echo ""
            echo -e "${YELLOW}Save this Gist ID to download later:${NC}"
            echo "  recowl --download $new_gist_id"
        else
            # Silent mode, log to file
            echo "$(date): Upload successful - Gist ID: $new_gist_id" >> "$LOG_FILE"
        fi
        return 0
    else
        # Upload failed
        if [ "$silent_mode" != "silent" ]; then
            echo -e "${RED}✗ Upload failed${NC}"
            # Show error message from GitHub API
            echo "$response" | jq -r '.message'
        else
            # Log error
            echo "$(date): Upload failed - $(echo "$response" | jq -r '.message')" >> "$LOG_FILE"
        fi
        return 1
    fi
}

# Download commands from GitHub Gist
download_from_gist() {
    # Get gist ID from first parameter
    local gist_id="$1"

    # Verify gist ID was provided
    if [ -z "$gist_id" ]; then
        echo -e "${RED}✗ Please provide a Gist ID${NC}"
        echo "Usage: recowl --download <gist_id>"
        return 1
    fi

    # Check if config file exists (need token)
    if [ ! -f "$CONFIG_FILE" ]; then
        echo -e "${RED}✗ GitHub token not configured. Run: recowl --config${NC}"
        return 1
    fi

    # Load GitHub token
    source "$CONFIG_FILE"

    echo -e "${BLUE}Downloading from GitHub Gist...${NC}"

    # Fetch gist from GitHub API
    # This is a GET request (default for curl)
    local response=$(curl -s \
        -H "Authorization: token $GITHUB_TOKEN" \
        https://api.github.com/gists/$gist_id)

    # Extract file content from JSON response
    local content=$(echo "$response" | jq -r '.files["recowl_commands.sh"].content')

    # Check if download was successful
    if [ "$content" != "null" ] && [ -n "$content" ]; then
        # Write content to commands file
        echo "$content" > "$COMMANDS_FILE"

        # Make it executable
        chmod +x "$COMMANDS_FILE"

        # Save this gist ID for future uploads
        # Check if GIST_ID already exists in config
        # -q means quiet (no output)
        if grep -q "GIST_ID=" "$CONFIG_FILE"; then
            # Update existing GIST_ID line
            # sed -i edits file in-place
            # s/old/new/ is substitution command
            sed -i "s/GIST_ID=.*/GIST_ID=$gist_id/" "$CONFIG_FILE"
        else
            # Add new GIST_ID line
            echo "GIST_ID=$gist_id" >> "$CONFIG_FILE"
        fi

        echo -e "${GREEN}✓ Downloaded successfully!${NC}"
        echo ""

        # Show what was downloaded
        list_commands
    else
        echo -e "${RED}✗ Download failed. Check your Gist ID and token${NC}"
    fi
}

# ============================================================================
# AUTOMATIC BACKUP SYSTEM (SYSTEMD)
# ============================================================================

# Setup automatic backups using systemd timers
# Backs up twice daily at 10 AM and 6 PM
setup_automatic_backup() {
    echo -e "${BLUE}Setting up automatic backups...${NC}"

    # Verify GitHub token is configured
    if [ ! -f "$CONFIG_FILE" ]; then
        echo -e "${RED}✗ Please configure GitHub token first: recowl --config${NC}"
        return 1
    fi

    # Paths for systemd files
    # User-level systemd files go in ~/.config/systemd/user
    local service_file="$HOME/.config/systemd/user/recowl-backup.service"
    local timer_file="$HOME/.config/systemd/user/recowl-backup.timer"

    # Create directory for systemd user files
    mkdir -p "$HOME/.config/systemd/user"

    # Create the service file
    # This defines WHAT to run
    cat > "$service_file" <<EOF
[Unit]
Description=Recowl Automatic Backup
After=network-online.target
Wants=network-online.target

[Service]
Type=oneshot
ExecStart=$HOME/.local/bin/recowl --upload-silent
StandardOutput=append:$LOG_FILE
StandardError=append:$LOG_FILE

[Install]
WantedBy=default.target
EOF

    # Create the timer file
    # This defines WHEN to run
    cat > "$timer_file" <<EOF
[Unit]
Description=Recowl Automatic Backup Timer
Requires=recowl-backup.service

[Timer]
OnCalendar=10:00
OnCalendar=18:00
Persistent=true

[Install]
WantedBy=timers.target
EOF

    # Reload systemd to recognize new files
    # --user means user-level systemd (no root needed)
    systemctl --user daemon-reload

    # Enable timer to start on boot
    systemctl --user enable recowl-backup.timer

    # Start timer immediately
    systemctl --user start recowl-backup.timer

    echo -e "${GREEN}✓ Automatic backups enabled!${NC}"
    echo -e "${BLUE}  Schedule: 10:00 AM and 6:00 PM daily${NC}"
    echo -e "${BLUE}  Logs: $LOG_FILE${NC}"
    echo ""
    echo -e "${YELLOW}Note: If your machine is off during backup time,${NC}"
    echo -e "${YELLOW}the backup will run as soon as you turn it on.${NC}"
    echo ""
    echo "Check status with: recowl --status"
}

# Disable automatic backups
disable_automatic_backup() {
    echo -e "${BLUE}Disabling automatic backups...${NC}"

    # Stop the timer
    # 2>/dev/null redirects errors to nowhere (silent if timer doesn't exist)
    systemctl --user stop recowl-backup.timer 2>/dev/null

    # Disable the timer
    systemctl --user disable recowl-backup.timer 2>/dev/null

    echo -e "${GREEN}✓ Automatic backups disabled${NC}"
}

# ============================================================================
# STATUS AND MONITORING
# ============================================================================

# Show comprehensive status of Recowl
show_status() {
    echo -e "${BLUE}Recowl Status${NC}"
    echo "----------------------------------------"

    # Check GitHub configuration
    if [ -f "$CONFIG_FILE" ]; then
        echo -e "${GREEN}✓${NC} GitHub token configured"

        # Load config to check for gist ID
        source "$CONFIG_FILE"
        if [ -n "$GIST_ID" ]; then
            echo -e "${GREEN}✓${NC} Gist ID: $GIST_ID"
        else
            echo -e "${YELLOW}!${NC} No Gist ID found (upload to create one)"
        fi
    else
        echo -e "${RED}✗${NC} GitHub token not configured"
    fi

    # Check last upload time
    if [ -f "$LAST_UPLOAD_FILE" ]; then
        # Read Unix timestamp from file
        local last_upload=$(cat "$LAST_UPLOAD_FILE")

        # Convert timestamp to human-readable date
        # date -d @timestamp (GNU date) or date -r timestamp (BSD date)
        local last_upload_date=$(date -d @$last_upload 2>/dev/null || date -r $last_upload 2>/dev/null)
        echo -e "${GREEN}✓${NC} Last upload: $last_upload_date"
    else
        echo -e "${YELLOW}!${NC} No uploads yet"
    fi

    # Check automatic backup status
    # is-active checks if timer is running
    # --quiet means no output, just exit code
    if systemctl --user is-active --quiet recowl-backup.timer; then
        echo -e "${GREEN}✓${NC} Automatic backups: ENABLED"
        echo ""
        echo "Next scheduled backups:"

        # Show next backup times
        # list-timers shows all timers
        # --no-pager prevents pagination
        # grep -A1 "NEXT" shows "NEXT" line plus 1 line after
        systemctl --user list-timers recowl-backup.timer --no-pager | grep -A1 "NEXT"
    else
        echo -e "${YELLOW}!${NC} Automatic backups: DISABLED"
        echo "  Enable with: recowl --setup-auto"
    fi

    # Show recent log entries
    if [ -f "$LOG_FILE" ]; then
        echo ""
        echo "Recent backup logs:"
        # tail -n 5 shows last 5 lines
        tail -n 5 "$LOG_FILE"
    fi

    echo "----------------------------------------"
}

# ============================================================================
# HELPER FUNCTIONS
# ============================================================================

# Silent upload for automatic backups
# This is called by systemd timer
upload_silent() {
    # Call upload_to_gist with "silent" parameter
    upload_to_gist "silent"
}

# ============================================================================
# MAIN SCRIPT LOGIC
# ============================================================================

# Initialize Recowl (create directories/files if needed)
init_recowl

# Process command-line arguments
# $1 is the first argument passed to the script
# case statement is like switch/case in other languages
case "$1" in
    # Help commands
    --help|-h)
        show_help
        ;;

    # List saved commands
    --list|-l)
        list_commands
        ;;

    # Run all saved commands
    --run|-r)
        run_commands
        ;;

    # Clear saved commands
    --clear|-c)
        clear_commands
        ;;

    # Configure GitHub token
    --config)
        configure_github
        ;;

    # Upload to GitHub Gist
    --upload|-u)
        upload_to_gist
        ;;

    # Silent upload (for systemd)
    --upload-silent)
        upload_silent
        ;;

    # Download from GitHub Gist
    # $2 is the second argument (the gist ID)
    --download|-d)
        download_from_gist "$2"
        ;;

    # Setup automatic backups
    --setup-auto)
        setup_automatic_backup
        ;;

    # Disable automatic backups
    --disable-auto)
        disable_automatic_backup
        ;;

    # Show status
    --status|-s)
        show_status
        ;;

    --version|-v)
    	echo "Recowl version $VERSION"
    	;;

    # No arguments provided, show help
    "")
        show_help
        ;;

    # Anything else is treated as a command to save
    # $@ means all arguments
    *)
        save_command "$@"
        ;;
esac
