---
name: vikunja
description: >-
  Query self-hosted Vikunja tasks, tickets, and projects on track.porchettos.space (strictly read-only).
  Use when the user asks to list tickets, search tasks, or inspect details for a task in Vikunja.
---

# Vikunja (Read-Only)

Query the self-hosted Vikunja instance at `https://track.porchettos.space`.
Access is **strictly read-only**. Do not attempt to create, edit, move, or delete tasks or projects.

## Token Resolution (SOPS On-Demand)

The helper script resolves the bot token **in-memory** on every execution without storing plaintext credentials on disk.
It checks for SOPS-encrypted files in this order:
1. `~/.config/vikunja/bot-agy.token.enc` (or `bot.token.enc` / `bot-pi.token.enc`)
2. `~/homelab/secrets/agy/vikunja_bot_token.txt.enc`
3. `~/homelab/secrets/pi/vikunja_bot_token.txt.enc`
4. `~/homelab/secrets/hermes/vikunja_bot_token.txt.enc`
5. Fallback: plaintext `~/.config/vikunja/bot-*.token` (`0600`) or `$VIKUNJA_TOKEN`

## Commands

Use the bundled script:
```bash
~/.agents/skills/vikunja/scripts/vikunja.sh <command>
```

- **List accessible projects**:
  ```bash
  ~/.agents/skills/vikunja/scripts/vikunja.sh projects
  ```

- **List tasks in a project** (defaults to `Homelab`):
  ```bash
  ~/.agents/skills/vikunja/scripts/vikunja.sh tasks [ProjectNameOrID]
  ```

- **Search tasks by query string**:
  ```bash
  ~/.agents/skills/vikunja/scripts/vikunja.sh search "<query>" [ProjectNameOrID]
  ```

- **Get task details**:
  ```bash
  ~/.agents/skills/vikunja/scripts/vikunja.sh get <task_id>
  ```

## Security & Rules

- **Zero Plaintext on Disk**: Always prefer sealing tokens with SOPS.
- **Do not output the raw token**: Never print the token to terminal stdout, logs, or chat responses.
- **Sablier wake-up**: Vikunja is behind Sablier; initial requests may take 5–10 seconds to spin up the container.
