# Branching

## Branches

| Branch | Purpose |
|--------|---------|
| `main` | Production. Matches the latest App Store release. |
| `release/1.0` | Frozen line for v1.0 App Review / hotfixes only. Tag: `1.0.3`. |
| `develop` | Integration for the next release (v1.1+). Branch new work from here. |
| `feature/*` | Short-lived feature branches (merge → `develop`). |
| `archive/*` | Old experiments kept for reference, not shipped. |

## Workflow

**App in review (now)**  
- Do **not** change `release/1.0` unless Apple requests a hotfix build.  
- New features go on `feature/*` branched from `develop`.

**Starting a feature**
```bash
git checkout develop
git pull origin develop
git checkout -b feature/my-feature
# … work, commit …
git checkout develop
git merge feature/my-feature
git push origin develop
```

**Shipping a release**
1. Cut `release/x.y` from `develop` when ready to submit.  
2. Bump build number, archive **PonticoContainer**, upload.  
3. After App Store approval, merge `release/x.y` → `main` and tag.

**Hotfix during review**
```bash
git checkout release/1.0
# fix, bump build, upload
git checkout main && git merge release/1.0
git checkout develop && git merge release/1.0
```

## Remotes

- `origin` → https://github.com/MirLeo/Pontico (canonical)  
- `courtswipe` → legacy repo; do not push new work there.

## Archive

`archive/pre-pontico-double-hand-tap` — motion-based double-tap scoring on pre-Pontico `MatchPoint` naming. Port to Pontico on a new `feature/double-hand-tap` branch when ready.
