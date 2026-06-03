#!/bin/bash

# Default destination type
TYPE="Shows"

# Parse flags (-m for Movies, -s for Shows)
while getopts "ms" opt; do
  case ${opt} in
    m ) TYPE="Movie Torrents" ;;  
    s ) TYPE="Shows"  ;;
    \? ) echo "Invalid option."; exit 1 ;;
  esac
done
shift $((OPTIND -1))

FINAL_MAGNET="$1"

if [ -z "$FINAL_MAGNET" ]; then
    echo "Usage: getshow [-m|-s] \"magnet_link\""
    exit 1
fi

# Sanitize magnet link 
FINAL_MAGNET=$(echo "$FINAL_MAGNET" | sed 's/&tr=[^&]*//g')

# Setup absolute paths
LOCAL_DIR="/home/khembo/Downloads/$TYPE"
TARGET_DIR="/media/usb/$TYPE"
CONFIG_DIR="/home/khembo/.config/transmission"
LOG_FILE="/home/khembo/Downloads/torrent_status.log"

# Recreate the configuration profile directories explicitly
mkdir -p "$CONFIG_DIR/resume"
mkdir -p "$CONFIG_DIR/torrents"
mkdir -p "$LOCAL_DIR"
sudo mkdir -p "$TARGET_DIR"

echo "Starting download for $TYPE in the background..."
echo "Tracking output live in: $LOG_FILE"

(
    echo "=========================================" >> "$LOG_FILE"
    echo "JOB STARTED AT: $(date)" >> "$LOG_FILE"
    echo "Target Directory: $TARGET_DIR" >> "$LOG_FILE"
    echo "=========================================" >> "$LOG_FILE"

    transmission-cli -g "$CONFIG_DIR" -w "$LOCAL_DIR" "$FINAL_MAGNET" \
        -tr udp://tracker.opentrackr.org:1337/announce \
        -tr udp://open.stealth.si:80/announce \
        -tr udp://tracker.torrent.eu.org:451/announce >> "$LOG_FILE" 2>&1
    
    if [ "$(ls -A "$LOCAL_DIR")" ]; then
        echo "Download finished! Moving files to USB..." >> "$LOG_FILE"
        sudo mv "$LOCAL_DIR"/* "$TARGET_DIR"/ >> "$LOG_FILE" 2>&1
        echo "Successfully moved to $TARGET_DIR at $(date)" >> "$LOG_FILE"
    else
        echo "ERROR: Download directory is empty. Transmission failed to pull data." >> "$LOG_FILE"
    fi
) &

echo "Download process detached! You can safely use your terminal."
