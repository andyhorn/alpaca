# Issue Tracker Configuration

## Type
GitHub

## Repository
https://github.com/andyhorn/alpaca

## Configuration Details

This repository uses GitHub Issues as its primary issue tracker. All work items, feature requests, and bug reports are tracked through GitHub Issues.

The `gh` CLI is used to interact with the issue tracker from the command line.

## PRs as a Request Surface

PRs are NOT treated as a request surface for triage. They are considered implementation artifacts rather than work requests.

## Access

- Anyone with read access to the repository can view issues
- Contributors can create and comment on issues
- Maintainers can close, label, and assign issues

## Integration

Agent skills like `to-tickets`, `triage`, and `to-spec` will read from and write to GitHub Issues using the `gh` CLI.

## Notes

- Ensure you have the GitHub CLI (`gh`) installed and authenticated with `gh auth login`
- Use `gh issue list` to view issues
- Use `gh issue create` to create new issues
- Labels should be created in GitHub before using them in agent workflows