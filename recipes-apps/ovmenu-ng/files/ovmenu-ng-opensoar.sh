#!/bin/bash
# Sourced by ovmenu-ng.sh. Expects: do_shell(), error_stop(), start_app(), select_app()
# OpenSoar exits with 0, 201, 202 or 205 (src/ExitValues.hpp), otherwise it failed.

clear
sync

while true
do
   start_app
   exit_value=$?
   case $exit_value in
     0) select_app ;;
     201) /sbin/reboot ;;
     202) /sbin/poweroff ;;
     205) /usr/bin/fw-upgrade.sh ;;
     1 | 134 | 138 | 139)
        echo
        error_stop "Crash in OpenSoar with exit value: $exit_value"
        do_shell ;;
     *)
        echo
        echo "OpenSoar finished with unknown exit value: '$exit_value'"
        # Enter restarts OpenSoar; any other key opens a shell.
        read -r -s -n1 key
        [ -z "$key" ] || do_shell ;;
   esac
done
