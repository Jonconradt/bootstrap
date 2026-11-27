# Publication Recovery

## Partial publication

Tag-triggered release workflows publish through a draft GitHub release. If
artifact creation, validation, or publication fails, the workflow deletes the
draft and retains the immutable source tag. No partial stable release is made
latest.

After correcting the failure, create a new immutable version and run the
release workflow for that version. Do not move or delete the original tag.

## Rollback

From a checkout with GitHub CLI authentication:

```sh
make release-rollback BAD_VERSION=vMAJOR.MINOR.PATCH GOOD_VERSION=vMAJOR.MINOR.PATCH
```

The rollback marks the bad GitHub release as prerelease and records the
superseding version in its release notes. The tag and artifacts are never
deleted or rewritten. Stable-channel operators must republish the superseding
release as the explicit latest release before closing the incident.
