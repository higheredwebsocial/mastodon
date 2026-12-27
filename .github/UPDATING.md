# Updating higheredweb.social

`main` is what the live site runs. **Merging a pull request to `main` deploys it.** Changes that only touch `.github` don't deploy.

## Routine updates

1. Every day, **Find Mastodon updates** looks for a new release in our current series and opens a pull request. To check right away, run it from the Actions tab.
2. Read the release notes linked in the pull request. Some releases need extra steps.
3. Wait for the checks to pass, then merge.
4. Watch **Deploy** in the Actions tab. If it fails before restarting, the old version keeps running.

The checks build the release and run its migrations on an empty test database. They don't run Mastodon's full test suite.

## Our own changes

Open a pull request like any other change. Never edit files on the server, because deploys stop if they find edits there. Updates keep our changes.

## Moving to a new series

For example, 4.7 to 4.8.

1. Read the release notes for every version in between, and check the server meets the new requirements.
2. Run **Find Mastodon updates** with the version, such as `v4.8.0`.
3. Review and merge. The automatic deploy will refuse, on purpose.
4. Run **Deploy** by hand with the new series box checked.

## When an update conflicts with our changes

The daily job fails and lists the files. On your computer:

```bash
git switch main && git pull && git switch -c update/mastodon-4.7
```

```bash
.github/scripts/prepare-update.sh
```

Fix the files it lists, `git add` them, commit, push, and open a pull request titled like `Update Mastodon to 4.7.11`.

## Undoing a change

Revert our own changes with a pull request. A Mastodon update can't be reverted once it is deployed, because the database has already changed. Fix it with another pull request instead.

## One-time setup

### 1. GitHub App

This lets the two repos work together without using anyone's personal account. In the organization: Settings → Developer settings → GitHub Apps → New GitHub App.

- Name: anything, such as `HEWS automation`. Homepage: this repo's address.
- Webhook: turn off **Active**.
- Repository permissions: **Actions**, **Contents** and **Pull requests**, all read and write.
- Install only on this account.

Create it, copy the **Client ID**, and generate a private key. Then choose **Install App** and give it only this repo and the server repo.

### 2. This repo's settings

- **Actions:** enable workflows. GitHub turns off scheduled workflows in forks, so also open **Find Mastodon updates** and enable it.
- **Environments:** create `automation`, limit it to the `main` branch, and add the secret `AUTOMATION_APP_KEY` with the full contents of the private key file. Then delete the downloaded file.
- **Secrets and variables → Actions → Variables** (repository variables, not environment ones):

| Name                | Value                                                                         |
| ------------------- | ----------------------------------------------------------------------------- |
| `AUTOMATION_APP_ID` | The app's Client ID                                                           |
| `DEPLOY_REPO`       | The server repo, as `owner/name`                                              |
| `DEPLOY_ENABLED`    | `true`, but only once the server is live. Until then, merging doesn't deploy. |

- **Rules → Rulesets:** for `main`, require a pull request with **0** approvals, require the checks `Build`, `Migrations` and `Automation`, and block force pushes.
- **General → Pull Requests:** allow only squash merging.

When more developers join, raise the required approvals to 1. Anyone who can merge here can run code on the live server.
