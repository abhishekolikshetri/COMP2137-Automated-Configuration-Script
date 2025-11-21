#!/bin/bash

# Ignore signals
trap "" INT HUP TERM

VERBOSE=0

log() {
    if [ "$VERBOSE" -eq 1 ]; then
        echo "$1"
    fi
}

error() {
    echo "ERROR: $1" >&2
}

# Parse arguments
while [ $# -gt 0 ]; do
    case "$1" in
        -verbose)
            VERBOSE=1
            ;;
        -name)
            HOSTNAME_DESIRED="$2"
            shift
            ;;
        -ip)
            IP_DESIRED="$2"
            shift
            ;;
        -hostentry)
            ENTRY_NAME="$2"
            ENTRY_IP="$3"
            shift 2
            ;;
        *)
            error "Unknown option $1"
            ;;
    esac
    shift
done

### --- NAME CONFIGURATION --- ###
if [ ! -z "$HOSTNAME_DESIRED" ]; then
    CURRENT_NAME=$(cat /etc/hostname)
    if [ "$CURRENT_NAME" != "$HOSTNAME_DESIRED" ]; then
        log "Changing hostname from $CURRENT_NAME to $HOSTNAME_DESIRED"
        echo "$HOSTNAME_DESIRED" > /etc/hostname
        hostnamectl set-hostname "$HOSTNAME_DESIRED"
        logger "Hostname changed to $HOSTNAME_DESIRED"
    else
        log "Hostname already set to $HOSTNAME_DESIRED"
    fi
fi

### --- IP CONFIGURATION --- ###
if [ ! -z "$IP_DESIRED" ]; then
    NETPLAN_FILE="/etc/netplan/50-cloud-init.yaml"
    CURRENT_IP=$(ip -4 addr show eth0 | grep -oP '(?<=inet\s)\d+(\.\d+){3}')

    if [ "$CURRENT_IP" != "$IP_DESIRED" ]; then
        log "Changing IP address from $CURRENT_IP to $IP_DESIRED"
        sed -i "s/[0-9]\{1,3\}\(\.[0-9]\{1,3\}\)\{3\}\/24/$IP_DESIRED\/24/" "$NETPLAN_FILE"
        netplan apply 2>/dev/null || error "Failed to apply netplan"
        logger "IP address changed to $IP_DESIRED"
    else
        log "IP already set to $IP_DESIRED"
    fi
fi

### --- HOST ENTRY CONFIGURATION --- ###
if [ ! -z "$ENTRY_NAME" ] && [ ! -z "$ENTRY_IP" ]; then
    if grep -q "$ENTRY_NAME" /etc/hosts; then
        CURRENT_ENTRY=$(grep "$ENTRY_NAME" /etc/hosts | awk '{print $1}')
        if [ "$CURRENT_ENTRY" != "$ENTRY_IP" ]; then
            log "Updating hosts entry for $ENTRY_NAME"
            sed -i "s/^.*$ENTRY_NAME/$ENTRY_IP $ENTRY_NAME/" /etc/hosts
            logger "Updated hosts entry: $ENTRY_NAME → $ENTRY_IP"
        else
            log "Hosts entry for $ENTRY_NAME already correct"
        fi
    else
        log "Adding new hosts entry: $ENTRY_NAME $ENTRY_IP"
        echo "$ENTRY_IP $ENTRY_NAME" >> /etc/hosts
        logger "Added hosts entry: $ENTRY_NAME → $ENTRY_IP"
    fi
fi
