@echo off
echo Playing the four alert sounds in the current mode...
echo.
call "%~dp0run-in-ubuntu.cmd" "echo '1/4  done        (Claude finished a turn)'; node play.js done; sleep 3; echo '2/4  permission  (numbered Yes/No confirm)'; node play.js permission; sleep 3; echo '3/4  waiting     (Claude is waiting on you)'; node play.js waiting; sleep 3; echo '4/4  save        (act by hand)'; node play.js save; sleep 3; echo; node voice.js status"
