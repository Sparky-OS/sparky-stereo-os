# notice.sh (SCENARIO): Stereo Variety started STARTS times in one login (quit in between), with an account whose
# pictures are all smaller than the screen; counts the "Filtering too strict?" notices at each start.
for n in $(seq "${STARTS:-3}"); do
	p=$(variety_pid); if [ -z "$p" ]; then session_run setsid /usr/bin/variety > "$CASE/variety-start$n.log" 2>&1 & fi
	wait_for '[ -n "$(variety_pid)" ]' 30
	sleep "${PER_START:-45}"
	mark "start $n: strict notices so far $(grep -c 'Filtering too strict' "$CASE/notifications.txt")"
	/usr/bin/variety --quit > /dev/null 2>&1; wait_for '[ -z "$(variety_pid)" ]' 30 || kill "$(variety_pid)"
	sleep 2
done
grep -E '^(filters_notice_shown|min_size)' "$HOME/.config/variety/variety.conf" > "$CASE/notice-keys.txt"
