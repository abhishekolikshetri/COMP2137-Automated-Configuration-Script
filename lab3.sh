#!/bin/bash

# Enable verbose mode if requested
VERBOSE=""
if [ "$1" = "-verbose" ]; then
    VERBOSE="-verbose"
    echo "Verbose mode enabled."
fi

echo "Starting Lab 3 deployment..."

### ---- SERVER 1 ---- ###
echo "Copying configure-host.sh to server1..."
if scp configure-host.sh remoteadmin@server1-mgmt:/root >/dev/null 2>&1; then
    echo "Uploaded to server1."
else
    echo "ERROR: Could not upload to server1."
    exit 1
fi

echo "Running configuration on server1..."
if ssh remoteadmin@server1-mgmt -- /root/configure-host.sh $VERBOSE     -name loghost -ip 192.168.16.3 -hostentry webhost 192.168.16.4; then
    echo "Server1 configured successfully."
else
    echo "ERROR: Failed to configure server1."
    exit 1
fi

### ---- SERVER 2 ---- ###
echo "Copying configure-host.sh to server2..."
if scp configure-host.sh remoteadmin@server2-mgmt:/root >/dev/null 2>&1; then
    echo "Uploaded to server2."
else
    echo "ERROR: Could not upload to server2."
    exit 1
fi

echo "Running configuration on server2..."
if ssh remoteadmin@server2-mgmt -- /root/configure-host.sh $VERBOSE     -name webhost -ip 192.168.16.4 -hostentry loghost 192.168.16.3; then
    echo "Server2 configured successfully."
else
    echo "ERROR: Failed to configure server2."
    exit 1
fi

### ---- LOCAL MACHINE ---- ###
echo "Updating local /etc/hosts entry for loghost..."
./configure-host.sh $VERBOSE -hostentry loghost 192.168.16.3

echo "Updating local /etc/hosts entry for webhost..."
./configure-host.sh $VERBOSE -hostentry webhost 192.168.16.4

echo "Lab 3 configuration completed successfully!"
