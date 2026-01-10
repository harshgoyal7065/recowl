# Recowl - Development Setup Recovery Tool

Save commands. Upload to cloud. Restore anywhere.

## Overview

Recowl is a command-line tool that helps developers save, backup, and restore their development environment setup commands. Never lose your carefully crafted setup scripts again!

## Features

- 🔧 **Save Commands**: Automatically save important setup commands as you use them
- ☁️ **Cloud Backup**: Upload commands to private GitHub Gists for safekeeping
- 🔄 **Easy Restore**: Download and run saved commands on new machines
- ⏰ **Auto Backup**: Set up automatic backups twice daily
- 📋 **Command Management**: List, run, and clear saved commands
- 🔒 **Private & Secure**: All gists are private by default

## Installation

### Quick Install

```bash
curl -sSL https://raw.githubusercontent.com/yourusername/recowl/main/install.sh | bash
```

### Manual Install

1. Clone the repository:
```bash
git clone https://github.com/yourusername/recowl.git
cd recowl
```

2. Run the installer:
```bash
./install.sh
# If permission denied, run: chmod +x install.sh && ./install.sh
```

3. Reload your shell:
```bash
source ~/.bashrc  # or restart terminal
```

### Dependencies

- `curl` - for downloading and API requests
- `jq` - for JSON parsing

**Install dependencies:**
- Ubuntu/Debian: `sudo apt install curl jq`
- macOS: `brew install curl jq`
- RedHat/CentOS: `sudo yum install curl jq`

## Quick Start

### 1. Configure GitHub Token

First, set up your GitHub Personal Access Token:

```bash
recowl --config
```

Create a token at: https://github.com/settings/tokens with `gist` scope.

### 2. Save Commands

Use `recowl` prefix for important setup commands:

```bash
recowl git clone https://github.com/user/awesome-project
recowl sudo apt install nodejs npm python3-pip
recowl npm install -g yarn typescript eslint
recowl pip3 install django flask requests
```

### 3. Upload to Cloud

Backup your commands to a private GitHub Gist:

```bash
recowl --upload
```

### 4. Restore on New Machine

On a new machine, download and run your saved setup:

```bash
recowl --download <gist_id>
recowl --run
```

## Usage

### Basic Commands

| Command | Description |
|---------|-------------|
| `recowl <command>` | Save and execute a command |
| `recowl --list` | List all saved commands |
| `recowl --run [file]` | Run saved commands |
| `recowl --upload` | Upload commands to GitHub Gist |
| `recowl --download <id>` | Download from GitHub Gist |
| `recowl --clear` | Clear all saved commands |
| `recowl --help` | Show help message |

### Configuration Commands

| Command | Description |
|---------|-------------|
| `recowl --config` | Configure GitHub token |
| `recowl --setup-auto` | Enable automatic backups |
| `recowl --disable-auto` | Disable automatic backups |
| `recowl --status` | Show backup status |

### Examples

**Save development setup commands:**
```bash
recowl sudo apt update && sudo apt upgrade -y
recowl curl -fsSL https://deb.nodesource.com/setup_18.x | sudo -E bash -
recowl sudo apt install -y nodejs
recowl npm install -g @angular/cli create-react-app
```

**View saved commands:**
```bash
recowl --list
```

**Run all saved commands:**
```bash
recowl --run
```

**Run commands from custom file:**
```bash
recowl --run ~/my-custom-setup.sh
```

**Upload to cloud backup:**
```bash
recowl --upload
```

**Download on new machine:**
```bash
recowl --download abc123xyz456
```

## Automatic Backups

Set up automatic backups that run twice daily (10 AM and 6 PM):

```bash
recowl --setup-auto
```

Check backup status:
```bash
recowl --status
```

Disable automatic backups:
```bash
recowl --disable-auto
```

## File Locations

- **Commands**: `~/.recowl/commands.sh`
- **Configuration**: `~/.recowl/config`
- **Logs**: `~/.recowl/upload.log`
- **Executable**: `~/.local/bin/recowl`

## Workflow

### Initial Setup
1. Install Recowl: `curl -sSL <install-url> | bash`
2. Configure GitHub: `recowl --config`
3. Enable auto-backup: `recowl --setup-auto`

### Daily Usage
1. Use `recowl` prefix for setup commands
2. Commands are automatically saved and executed
3. Automatic backups happen twice daily

### New Machine Setup
1. Install Recowl
2. Configure GitHub token
3. Download commands: `recowl --download <gist_id>`
4. Run setup: `recowl --run`

## Security

- All GitHub Gists are **private** by default
- GitHub token stored with restricted permissions (600)
- Only `gist` scope required for GitHub token
- No sensitive data exposed in uploads

## Troubleshooting

### Command not found
```bash
# Add to PATH manually
export PATH="$HOME/.local/bin:$PATH"
echo 'export PATH="$HOME/.local/bin:$PATH"' >> ~/.bashrc
```

### GitHub API errors
- Verify token has `gist` scope
- Check internet connection
- Reconfigure: `recowl --config`

### Automatic backups not working
```bash
# Check systemd status
systemctl --user status recowl-backup.timer

# View logs
recowl --status
```

## Contributing

1. Fork the repository
2. Create a feature branch
3. Make your changes
4. Test thoroughly
5. Submit a pull request

## License

MIT License - see LICENSE file for details.

## Support

- Create an issue on GitHub
- Check existing issues for solutions
- Review logs at `~/.recowl/upload.log`