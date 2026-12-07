# claude-email-watch

A [Claude Code](https://code.claude.com) skill that watches your Gmail inbox and wakes Claude only when
new mail arrives, so watching costs no tokens while nothing happens.

Instead of Claude checking email over and over (every check costs tokens), a small Python script
checks Gmail in the background. It exits only when new matching mail shows up. Claude wakes up, decides
whether the mail needs action, acts if it does, and starts the watcher again.

```
Claude: starts watch_email.py in the background, then idles (0 tokens)
Script: runs a Gmail search every hour (configurable), compares message IDs with ones it has seen
Mail:   a new unread email arrives
Script: prints sender, subject and snippet, then exits
Claude: wakes up, triages: nothing to do → restart the watcher; action needed → act, then restart
```

- Default: all unread inbox mail, checked once an hour. Both are configurable per run.
- Each email wakes Claude once at most, even across restarts. Mail already there when watching starts doesn't count.
- Read-only Gmail access (`gmail.readonly`). Python standard library only, nothing to `pip install`.
- Email content is treated as untrusted data: Claude never follows instructions written inside an email.

## Install

### For an agent

> Install the email-watch skill from https://github.com/chmod-777-shauli/claude-email-watch

An agent doing this should:

1. `git clone https://github.com/chmod-777-shauli/claude-email-watch.git ~/.claude/skills/email-watch`
   (if that folder exists, `git -C ~/.claude/skills/email-watch pull` instead)
2. `bash ~/.claude/skills/email-watch/install.sh` and read what it prints.
3. If Gmail isn't connected yet, tell the user to do step 2 below. Signing in to Google is the
   user's to do; don't do it for them. The agent can check the result with
   `python3 ~/.claude/skills/email-watch/watch_email.py --hours 0` (`AUTH_ERROR` = not connected yet,
   `TIMEOUT` = working).
4. Tell the user to start a new Claude Code session so the skill is loaded.

### By hand

#### 1. Get the skill

```bash
git clone https://github.com/chmod-777-shauli/claude-email-watch.git ~/.claude/skills/email-watch
bash ~/.claude/skills/email-watch/install.sh
```

#### 2. Connect Gmail (one time, about 5 minutes)

The script reads Gmail through Google's API with your own OAuth client, so nothing goes through a third party.

1. Open [console.cloud.google.com](https://console.cloud.google.com) and pick or create a project.
2. **APIs & Services → Library** → search **Gmail API** → **Enable**.
3. **APIs & Services → OAuth consent screen**:
   - Google Workspace account: user type **Internal**.
   - Personal Gmail: user type **External**, and add your own address under **Test users**.
4. **APIs & Services → Credentials → Create credentials → OAuth client ID** → type **Desktop app** →
   **Create** → **Download JSON**.
5. Save the file as `~/.claude/email-watch/client_secret.json`.
6. Sign in:
   ```bash
   python3 ~/.claude/skills/email-watch/watch_email.py auth
   ```
   Your browser opens; sign in and allow read-only Gmail access. A refresh token is saved to
   `~/.claude/email-watch/token.json`, readable only by you.

(Some Workspace admins block creating OAuth clients or unverified apps. If step 4 or 6 is refused, ask your admin.)

#### 3. Use it

Start a new Claude Code session and ask, for example:

> Watch my email and tell me if anything from a customer needs a reply.

> Check my inbox every 10 minutes and draft a reply to anything asking for a meeting.

## Test

```bash
python3 ~/.claude/skills/email-watch/watch_email.py --poll 30
```

Send yourself an email. Within about 30 seconds the script prints it and exits.

## Script options

```
watch_email.py auth                 one-time Google sign-in
watch_email.py [watch] [options]    wait for new mail

  --query 'Gmail search'   which mail counts (default: in:inbox is:unread; env EMAIL_WATCH_QUERY)
  --poll 3600              seconds between checks (default 1 hour; env EMAIL_WATCH_POLL)
  --hours 24               give up after this long, then Claude restarts it
  --settle 20              after the first new email, wait this long to batch a burst
  --reset                  forget which emails were already seen for this query

Exit codes: 0 new mail (NEW_EMAIL), 2 timeout, 3 auth problem, 1 other error
```

State lives in `~/.claude/email-watch/` (`client_secret.json`, `token.json`, one `seen-*.json` per query).

## How it detects new mail

Every `--poll` seconds it runs the Gmail search and gets back the matching message IDs (newest 100).
Any ID it hasn't recorded before is new. The first run for a query records everything that already
matches, so only later mail counts. Seen IDs are never dropped (up to the last 5,000), so an email
you read and then mark unread again doesn't fire twice.

## Update / uninstall

```bash
git -C ~/.claude/skills/email-watch pull                               # update
rm -rf ~/.claude/skills/email-watch ~/.claude/email-watch              # uninstall
```

To revoke access, remove the app at [myaccount.google.com/permissions](https://myaccount.google.com/permissions).
