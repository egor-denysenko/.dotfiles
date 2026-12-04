---
name: seal-of-approval
description: Approve a PR with a GIF.
disable-model-invocation: true
---

# seal-of-approval

Approve the PR with the seal GIF as the only review comment. No review, no checks.

Run the `seal-of-approval` script (on PATH, so it works outside the skill too):

```bash
seal-of-approval [PR] "<alt text>"
```

Use the PR the user names; omit `PR` for the current branch's PR. Write the alt
text in the PR's language. If the script fails, report the error and stop.
Otherwise reply with the PR link it prints.
