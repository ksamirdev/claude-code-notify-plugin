# claude-code-notify-plugin

Notifications for Claude Code. Notifies you when Claude is idle and waiting for you to take action – whether it has been successful, failed, or needs your consent.

Notifications are set to be triggered after a delay of 60 seconds. However, if Claude resumes operations before this, the notification will be canceled.

## What triggers a notification

- Claude finished a task
- Claude failed
- Claude is asking for permission
- A tool wants your input

## Platforms

### macOS

- Uses `terminal-notifier`
- Install using `brew install terminal-notifier`
- Will require you to give permission for notifications in system settings

### Linux

- Uses `notify-send` from libnotify
- Install using package manager (like `apt install libnotify-bin`, `pacman -S libnotify`, etc)

## Dependencies

- `jq` for parsing the hook payload

## Install

```
/plugin marketplace add ksamirdev/claude-code-notify-plugin
/plugin install notify@ksamirdev
```
