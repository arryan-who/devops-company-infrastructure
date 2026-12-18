# Git Workflow and Merge Conflict Resolution

## Feature Branch Workflow

Two feature branches were created from the main branch:

- `feature/readme-deployment-docs`
- `feature/readme-monitoring-docs`

Each branch contained a separate README documentation improvement.

## Merge Conflict

Both branches modified the same `Project Status` section in `README.md`.

When the second branch was merged into `main`, Git reported:

`CONFLICT (content): Merge conflict in README.md`

Automatic merging failed because both branches had different changes in the same section.

## Conflict Resolution

1. Inspected the conflicted README file.
2. Identified the `<<<<<<<`, `=======`, and `>>>>>>>` conflict markers.
3. Combined the deployment and monitoring documentation.
4. Removed all conflict markers.
5. Checked the file using `git diff --check`.
6. Staged the resolved file using `git add README.md`.
7. Completed the merge with a Git commit.

## Result

The conflict was successfully resolved in commit `7e8e37e`.

Both deployment and monitoring documentation were preserved in the final README.

## Commands Used

```bash
git switch main
git merge feature/readme-deployment-docs
git merge feature/readme-monitoring-docs
git status
git add README.md
git commit -m "merge: resolve README documentation conflict"
git log --oneline --graph --decorate
```
