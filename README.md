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
- Connects with a Google **app password** over IMAP: about 2 minutes, no Google Cloud project.
  (A read-only Google Cloud OAuth option is there too.) Python standard library only, nothing to `pip install`.
- Email content is treated as untrusted data: Claude never follows instructions written inside an email.

## Install

### For an agent

> Install the email-watch skill from https://github.com/chmod-777-shauli/claude-email-watch

An agent doing this should:

1. `git clone https://github.com/chmod-777-shauli/claude-email-watch.git ~/.claude/skills/email-watch`
   (if that folder exists, `git -C ~/.claude/skills/email-watch pull` instead)
2. `bash ~/.claude/skills/email-watch/install.sh` and read what it prints.
3. If Gmail isn't connected yet, tell the user to do step 2 below. The user creates the app password
   and runs `setup-imap` in their own terminal; never ask for, type or handle the password yourself.
   Check the result with `python3 ~/.claude/skills/email-watch/watch_email.py --hours 0`
   (`AUTH_ERROR` = not connected yet, `TIMEOUT` = working).
4. Tell the user to start a new Claude Code session so the skill is loaded.

### By hand

#### 1. Get the skill

```bash
git clone https://github.com/chmod-777-shauli/claude-email-watch.git ~/.claude/skills/email-watch
bash ~/.claude/skills/email-watch/install.sh
```

#### 2. Connect Gmail (one time, about 2 minutes)

1. Make sure **2-Step Verification** is on for your Google account
   ([myaccount.google.com/security](https://myaccount.google.com/security)).
2. Create an app password at [myaccount.google.com/apppasswords](https://myaccount.google.com/apppasswords)
   (any name, e.g. "Claude email-watch"). Copy the 16-letter password.
3. Run, and paste it when asked:
   ```bash
   python3 ~/.claude/skills/email-watch/watch_email.py setup-imap
   ```
   It checks the login and saves your address and app password to `~/.claude/email-watch/imap.json`,
   readable only by you. `install.sh` offers to do this step for you.

Good to know:
- An app password can do anything with your mail over IMAP. The script only reads: it opens mail
  read-only and never marks messages as read. Revoke it anytime on the same app-passwords page.
- If the app-passwords page says the setting isn't available, your Workspace admin has blocked app passwords
  (or your account uses security keys only / Advanced Protection). Use the Google Cloud option below instead.

<details>
<summary><b>Alternative: Google Cloud OAuth (read-only access, about 5 minutes)</b></summary>

Use this if app passwords are blocked, or if you want the script limited to read-only access.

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
   Your browser opens; allow read-only Gmail access. A refresh token is saved to
   `~/.claude/email-watch/token.json`, readable only by you.

If both are set up, IMAP is used. Force one with `--backend imap` or `--backend api`.
</details>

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
watch_email.py setup-imap           one-time: connect with an app password (recommended)
watch_email.py auth                 one-time alternative: Google Cloud OAuth, read-only
watch_email.py [watch] [options]    wait for new mail

  --query 'Gmail search'   which mail counts (default: in:inbox is:unread; env EMAIL_WATCH_QUERY)
  --poll 3600              seconds between checks (default 1 hour; env EMAIL_WATCH_POLL)
  --hours 24               give up after this long, then Claude restarts it
  --settle 20              after the first new email, wait this long to batch a burst
  --reset                  forget which emails were already seen for this query
  --backend auto|imap|api  auto = IMAP if set up, else Google Cloud OAuth

Exit codes: 0 new mail (NEW_EMAIL), 2 timeout, 3 auth problem, 1 other error
```

State lives in `~/.claude/email-watch/` (`imap.json`, or `client_secret.json` + `token.json`; one `seen-*.json` per query).

## How it detects new mail

Every `--poll` seconds the script runs your Gmail search:

- **IMAP:** it opens All Mail read-only and runs the search with Gmail's own search syntax (`X-GM-RAW`).
  New mail gets a higher UID than anything before it, so "new" means a match above the highest UID the
  script has recorded. An old email you mark unread again has an old UID and doesn't fire.
- **Google Cloud API:** it lists the matching message IDs (newest 100) and compares them with the IDs it has
  recorded (up to the last 5,000), so an email that drops out of the search and comes back doesn't fire twice.

Either way, the first run for a query records the starting point, so only mail arriving after that counts.
Message `id`/`threadId` in the output are Gmail IDs, so a Gmail connector can open the full message.

## Update / uninstall

```bash
git -C ~/.claude/skills/email-watch pull                               # update
rm -rf ~/.claude/skills/email-watch ~/.claude/email-watch              # uninstall
```

To revoke access: delete the app password at [myaccount.google.com/apppasswords](https://myaccount.google.com/apppasswords),
or for the OAuth option remove the app at [myaccount.google.com/permissions](https://myaccount.google.com/permissions).
