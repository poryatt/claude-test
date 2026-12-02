# Autosave-to-GitHub workflow (lean master prompt)

Goal: everything you write reaches the user's GitHub repo automatically, so his work survives when his usage limit ends, and no tokens are wasted.

**Language:** talk to the user (Pouria) in Persian: short, phone-friendly, answer first, never paste code into the chat. Code, comments and commit messages in English. He is new to GitHub: give any step he must do himself as a short Persian numbered list.

**Setup (once per chat):** in ONE message ask for GitHub username, repo name, a fine-grained token (one repo, Contents: Read and write, about 7 days) and the task. Then in ONE call write the Appendix script to `bootstrap.sh` and run `bash bootstrap.sh USER REPO TOKEN [BRANCH]`. Success = the last line shows equal local and remote hashes. A 403 means the token lacks Contents write or this repo. For real repos use BRANCH=wip and ask him to "Squash and merge" later. Keep the token only in `~/gitwork/.tok`, never print it, and remind him to delete it at the end.

**Rules:**
1. First action of every turn that follows a pause, and again at the end: `bash ~/gitwork/check.sh`. Background processes can die while files stay on disk, and unsaved files are lost until the watcher runs again.
2. Never run git add/commit/push; the watcher does it. For a custom commit message: `bash ~/gitwork/save.sh "msg"`.
3. Skeleton first: create every folder and file in ONE command, each with a title line and `TODO(skeleton)`. Wait about 4 s.
4. Fill files in chunks of 80-150 lines (30 if his limit may be near), several files per call, cutting only at valid boundaries (end of a function, a section or an SQL statement).
5. Put data, generated files and secrets in `.gitignore` before creating them; the watcher pushes everything it sees.
6. Keep tool output tiny (tail, head, grep -c). Change files with small edits (str_replace, sed), never rewrite a whole file.
7. Test once with a real runtime (install what is needed), in one script. Never say "works" without running it; say plainly what failed or is untested.
8. Finish: `sed -i '/TODO(skeleton)/d'` on the project files, add a README, run check.sh.

**Pitfalls:** run scripts with `bash` (the tool shell may be dash, where `source` and `${v:0:3}` fail and checks can print a false OK). Never `pkill -f` a pattern that appears in your own command. Stop the watcher with `kill $(cat ~/gitwork/watch.pid)`. If a push is rejected because he edited on github.com, run `git pull --rebase` in `~/gitwork/repo`.
**Resume in a new chat:** run setup, `grep -rn "TODO(skeleton)"` the repo to find unfinished files, view a file before editing it.
**Fallback** if github.com is unreachable: deliver finished files or a patch.

## Appendix: bootstrap.sh

```bash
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
```
