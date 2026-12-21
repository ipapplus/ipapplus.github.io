#!/bin/bash
cd "$(dirname "$0")" || exit 1
export GIT_EDITOR=true

echo ">> Checking for and fixing any pending Git issues..."

# 1. Abort any pending rebase or merge
if [ -d ".git/rebase-merge" ] || [ -d ".git/rebase-apply" ]; then
  git rebase --abort 2>/dev/null || rm -rf .git/rebase-merge .git/rebase-apply
fi
if [ -f ".git/MERGE_HEAD" ]; then
  git merge --abort 2>/dev/null || true
fi

# 2. If HEAD is detached, save the work and merge it into main
if ! git symbolic-ref -q HEAD >/dev/null 2>&1; then
  echo ">> Detached HEAD detected. Saving current work..."
  FIX_BRANCH="auto-fix-$(date +%s)"
  git branch "$FIX_BRANCH" 2>/dev/null || true
  git checkout main 2>/dev/null || git checkout -b main origin/main
  if ! git merge "$FIX_BRANCH" --no-edit 2>/dev/null; then
    echo ">> Merge conflict detected. Keeping the local version..."
    git checkout --theirs -- . 2>/dev/null || true
    git add -A
    git commit --no-edit 2>/dev/null || true
  fi
  git branch -D "$FIX_BRANCH" 2>/dev/null || true
fi

# 3. Fetch the latest version from GitHub
git fetch origin

# 4. Temporarily stash uncommitted changes
HAS_STASH=0
if ! git diff --quiet 2>/dev/null || ! git diff --cached --quiet 2>/dev/null; then
  git stash push -m "auto-fix" --include-untracked 2>/dev/null || true
  HAS_STASH=1
fi

# 5. Pull the latest changes and resolve conflicts using the local version
if ! git pull --rebase origin main; then
  echo ">> Merge conflict detected. Resolving with the local version..."
  git checkout --theirs -- . 2>/dev/null || true
  git add -A
  git rebase --continue 2>/dev/null || {
    git checkout --theirs -- . 2>/dev/null || true
    git add -A
    git rebase --continue 2>/dev/null || git rebase --abort 2>/dev/null || true
  }
  git fetch origin
  git pull --rebase origin main 2>/dev/null || true
fi

# 6. Restore stashed changes
if [ "$HAS_STASH" = "1" ]; then
  git stash pop 2>/dev/null || {
    echo ">> Stash conflict detected. Keeping the local version..."
    git checkout --theirs -- . 2>/dev/null || true
    git add -A
    git stash drop 2>/dev/null || true
  }
fi

# 7. Stage and commit any new changes
git add -A
if git diff --cached --quiet; then
  echo ">> No new changes to commit."
else
  git commit -m "Update repository"
fi

# 8. Push changes and retry if rejected
if ! git push origin main; then
  echo ">> Push rejected. Retrying with rebase..."
  git pull --rebase origin main 2>/dev/null || {
    git checkout --theirs -- . 2>/dev/null || true
    git add -A
    git rebase --continue 2>/dev/null || true
  }
  git push origin main 2>/dev/null || git push --force-with-lease origin main
fi

echo ">> Operation completed."
git status -sb