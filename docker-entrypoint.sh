#!/bin/sh
set -eu

data_dir="/home/appuser/data"

# Compose can create a missing bind-mount directory as root. Prepare it before
# dropping privileges so appuser can initialize the database and downloads.
mkdir -p "$data_dir"
chown -R appuser:appuser "$data_dir"

# Gate writing downloads into the container's local storage behind an admin
# login (browser downloads stay unrestricted for everyone). This is off by
# default so an existing deployment keeps working without an admin account;
# set it to 1 to require login for saving files into the container.
export MUSIC_DL_REQUIRE_AUTH_FOR_LOCAL_DOWNLOAD="${MUSIC_DL_REQUIRE_AUTH_FOR_LOCAL_DOWNLOAD:-0}"

exec su-exec appuser:appuser "$@"
