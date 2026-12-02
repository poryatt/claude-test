#!/bin/bash
# Auto-sync bootstrap. Usage: bash bootstrap.sh GH_USER REPO TOKEN [BRANCH]
# Sets up ~/gitwork (scripts + token), clones the repo, starts a watcher that commits and pushes every change.
U=$1; R=$2; T=$3; B=${4:-main}; W=$HOME/gitwork
[ -z "$T" ] && { echo "usage: bash bootstrap.sh GH_USER REPO TOKEN [BRANCH]"; exit 1; }
mkdir -p "$W" && cd "$W" || exit 1
printf '%s' "$T" > .tok && chmod 600 .tok
printf 'D="%s/repo"\nB="%s"\nURL="https://%s:$(cat %s/.tok)@github.com/%s/%s.git"\n' "$W" "$B" "$U" "$W" "$U" "$R" > config.sh

cat > save.sh <<'EOF'
#!/bin/bash
source "$HOME/gitwork/config.sh"; cd "$D" || exit 1
git add -A; git commit -q -m "${1:-save}" >/dev/null 2>&1
if OUT=$(git push -q "$URL" "$B" 2>&1); then echo "pushed: $1"
else echo "PUSH FAILED: $(echo "$OUT" | sed -E 's/(github_pat_|ghp_)[A-Za-z0-9_]+/***/g' | tail -2)"; fi
EOF

cat > watch.sh <<'EOF'
#!/bin/bash
source "$HOME/gitwork/config.sh"; cd "$D" || exit 1
while true; do
  if [ -n "$(git status --porcelain)" ]; then
    sleep 0.2
    "$HOME/gitwork/save.sh" "live: $(git status --porcelain | head -2 | awk '{print $2}' | tr '\n' ' ')" >> "$HOME/gitwork/watch.log" 2>&1
  else
    inotifywait -t 2 -r -q -e modify,create,delete,move --exclude '\.git/' . >/dev/null 2>&1
    [ $? -eq 1 ] && sleep 2   # rc 1 = inotifywait failed; avoid a busy loop
  fi
done
EOF

cat > check.sh <<'EOF'
#!/bin/bash
# Health check. Also restarts the watcher if it is not running.
source "$HOME/gitwork/config.sh"; cd "$D" || exit 1; W="$HOME/gitwork"
if kill -0 "$(cat "$W/watch.pid" 2>/dev/null)" 2>/dev/null; then echo "watcher: running"
else setsid nohup "$W/watch.sh" >/dev/null 2>&1 < /dev/null & echo $! > "$W/watch.pid"; sleep 1; echo "watcher: (re)started"; fi
echo "local $(git rev-parse --short HEAD 2>/dev/null) | remote $(git ls-remote "$URL" "$B" 2>/dev/null | cut -c1-7) | uncommitted $(git status --porcelain | wc -l)"
grep -i -E "fail|rejected|denied|fatal" "$W/watch.log" 2>/dev/null | tail -2
EOF
chmod +x save.sh watch.sh check.sh

command -v inotifywait >/dev/null || { apt-get install -y inotify-tools >/dev/null 2>&1 || { apt-get update >/dev/null 2>&1; apt-get install -y inotify-tools >/dev/null 2>&1; }; }
command -v inotifywait >/dev/null || echo "WARNING: inotify-tools missing, the watcher cannot work"

source ./config.sh
[ -d "$D/.git" ] || git clone -q "$URL" "$D" 2>&1 | sed -E 's/(github_pat_|ghp_)[A-Za-z0-9_]+/***/g'
cd "$D" || { echo "CLONE FAILED (check repo name and token)"; exit 1; }
git remote set-url origin "https://github.com/$U/$R.git"
git config user.name "AI Assistant"; git config user.email "assistant@example.com"
git checkout -q -B "$B" 2>/dev/null

"$W/check.sh"
echo smoke > smoke-test.md; sleep 4; rm -f smoke-test.md; sleep 3
echo "--- smoke test (local and remote must match):"; "$W/check.sh"
