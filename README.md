# TundraSoft GitHub Actions Runner

An ephemeral, self-hosted GitHub Actions runner image: GitHub's official
runner (Ubuntu) plus git, unzip, jq, the GitHub CLI (`gh`) and Google
Chrome. Each container
registers one runner, runs one job, removes itself and exits; your
orchestrator starts a fresh one, so nothing carries over between jobs.

- Docker Hub: `tundrasoft/gh-runner`
- GHCR: `ghcr.io/tundrasoft/gh-runner`

Rebuilt every Monday with the latest runner release. The runners do not
self-update, and GitHub refuses runners that fall too far behind, so
redeploy after a rebuild (`docker stack deploy --resolve-image always ...`).

## Tags

| Tag | Meaning |
| --- | --- |
| `latest` | The newest build |
| `<runner>` e.g. `2.339.0` | The newest build of that runner version |
| `<runner>-<yyyymmdd>` | One build, never moved: pin this to roll back |

`linux/amd64` only: Google ships no Chrome for arm64 Linux.

## Configuration

| Variable | Required | Meaning |
| --- | --- | --- |
| `GH_REPO` | one of | `owner/name`: a repository runner |
| `GH_ORG` | one of | an organisation runner |
| `GH_PAT_FILE` | | Path of the token file (default `/run/secrets/gh_runner_pat`) |
| `GH_PAT` | | The token itself, when no file is mounted (prefer the file) |
| `RUNNER_LABELS` | | Comma-separated labels (default `docker`) |
| `RUNNER_NAME_PREFIX` | | Name prefix (default `runner`) |
| `RUNNER_GROUP` | | Runner group (organisation runners) |

The token is a fine-grained personal access token used only to fetch
short-lived registration tokens:

- repository runner: the repository, **Administration: Read and write**;
- organisation runner: **Self-hosted runners: Read and write** on the organisation.

Use the image only for private repositories, or with runner groups that
public repositories cannot reach: a fork's pull request could otherwise run
code on your machine.

## Deploying

See [examples/swarm.stack.yml](examples/swarm.stack.yml). In a workflow:

```yaml
runs-on: [self-hosted, docker]
```

Jobs that need Docker themselves (`services:`, image builds) need the host's
Docker socket mounted, which gives the job control of the host; keep those on
GitHub-hosted runners unless the machine does nothing else.

## Testing

```bash
docker build --platform linux/amd64 -t gh-runner:test .
./tests/smoke.sh gh-runner:test
```
