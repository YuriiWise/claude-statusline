# claude-statusline

Custom status line for [Claude Code](https://docs.claude.com/en/docs/claude-code/statusline).

Shows: model, effort level, current dir + added dirs, git branch, context usage bar, 5h and 7d rate limit bars with reset times, session cost and duration.

## Requirements

- `bash`, `jq`, `git`

## Install

```bash
curl -o ~/.claude/statusline.sh https://raw.githubusercontent.com/YuriiWise/claude-statusline/main/statusline.sh
chmod +x ~/.claude/statusline.sh
```

Add to `~/.claude/settings.json`:

```json
"statusLine": {
  "type": "command",
  "command": "bash ~/.claude/statusline.sh"
}
```
