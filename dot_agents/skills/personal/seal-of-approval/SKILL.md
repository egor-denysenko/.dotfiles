---
name: seal-of-approval
description: Approve a PR with a GIF.
disable-model-invocation: true
---

# seal-of-approval

Approve the PR with this GIF as the only review comment. No review, no checks.

Use the PR the user names, otherwise the one of the current branch. Write the alt text in the PR's language:

```bash
gh pr review <pr> --approve --body "![<alt text>](https://media1.tenor.com/m/OgZ2dyl2uTAAAAAC/seal-seal-of-approval.gif)"
```

If GitHub refuses, report the error and stop. Reply with the PR link.
