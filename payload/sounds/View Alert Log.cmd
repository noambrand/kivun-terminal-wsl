@echo off
call "%~dp0run-in-ubuntu.cmd" "if [ -s alerts.log ]; then tail -n 40 alerts.log; else echo 'No alerts logged yet.'; fi"
