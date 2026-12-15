# Run Gage in CI

[← Gage](README.md)

Add Gage to your CI, and it checks every pull request for doc drift before it merges.
`--format junit` writes JUnit XML, which Jenkins, CircleCI, Azure Pipelines, and Buildkite show as test results: each blocking flag is a failing test.

## When you'd want it

- Several people or agents change the code, and nobody reads every doc.
- Your docs live in the same repository as the code: READMEs, API references, and runbooks.
- You already run `gage check` before each commit and want the same guard on changes that skip the hook: edits in the browser, bots, and `--no-verify`.

Report existing repository drift with `gage audit`.

## Set it up

1. **Clone with full history:** `fetch-depth: 0` on GitHub's checkout step, `GIT_DEPTH: 0` on GitLab, or `git fetch --unshallow` anywhere else. A shallow clone can't find where the branch started.
2. **Install Gage and ast-grep:** `pip install git+https://github.com/JACK-COM/gage ast-grep-cli`, or the same two with `uv tool install`. Without ast-grep, CI skips the code comments your own machine checks.
3. **Run the check against the branch the pull request merges into:** `gage check "origin/$TARGET...HEAD"`, with `$TARGET` set from your CI (`github.base_ref` on GitHub, `CI_MERGE_REQUEST_TARGET_BRANCH_NAME` on GitLab).
4. **Add a report format, so flags show on the diff:** `--format github`, `--format codequality` for GitLab, or `--format junit` for any CI that reads test results.

The examples below do all four.

### GitHub Actions

```yaml
on: pull_request
jobs:
  docs:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v7
        with:
          fetch-depth: 0
      - uses: astral-sh/setup-uv@v10.4.2
      - run: uv tool install git+https://github.com/JACK-COM/gage && uv tool install ast-grep-cli
      - run: gage check "origin/$BASE...HEAD" --format github
        env:
          BASE: ${{ github.base_ref }}
```

`--format github` puts each flag on the diff: blocking flags as errors, check-by-hand flags as warnings. Check out the repository at the workspace root (no `path:` on the checkout step), or the notes can't find their files.

### GitLab

```yaml
gage:
  image: python:3.12
  rules:
    - if: $CI_PIPELINE_SOURCE == "merge_request_event"
  variables:
    GIT_DEPTH: 0
  script:
    - pip install git+https://github.com/JACK-COM/gage ast-grep-cli
    - git fetch origin "$CI_MERGE_REQUEST_TARGET_BRANCH_NAME"
    - gage check "origin/$CI_MERGE_REQUEST_TARGET_BRANCH_NAME...HEAD" --format codequality > gl-code-quality-report.json
  artifacts:
    when: always
    reports:
      codequality: gl-code-quality-report.json
```

`--format codequality` writes GitLab's Code Quality report, with blocking flags as blockers.

### Any other CI

`--format junit` writes JUnit XML, which most CI systems show as test results: each blocking flag is a failing test. A reporter that reads a failure's `file` and `line`, such as `mikepenz/action-junit-report`, places it on the diff.

Without `--format`, Gage prints its usual text report. The exit code is the same in every format: 1 when the change adds drift, 0 when it doesn't.

## Notes

### Large repositories

Use a treeless clone, and restore the [removal cache](README.md#keep-a-removal-cache) between jobs. A treeless clone downloads commits without their files, and Gage reads history from the cache instead. On a 72,000-commit repository, that cut the clone from 80 seconds to 15, and Gage dated a name in 2 seconds.

Never use a treeless clone without the cache: git then fetches files for every commit Gage reads, and the same check ran for 50 minutes before it was stopped.

The pull request job only restores the cache, so it never uploads a copy:

```yaml
      - uses: actions/checkout@v7
        with:
          fetch-depth: 0
          filter: tree:0
      - uses: actions/cache/restore@v6
        with:
          path: ${{ runner.temp }}/gage
          key: gage-${{ github.run_id }}
          restore-keys: gage-
      - run: gage check "origin/$BASE...HEAD" --format github
        env:
          BASE: ${{ github.base_ref }}
          GAGE_CACHE: ${{ runner.temp }}/gage
```

One scheduled job on your default branch keeps the cache warm and saves it:

```yaml
on:
  schedule:
    - cron: "0 * * * *"   # hourly; pull requests read the commits since on their own
  workflow_dispatch:
jobs:
  gage-cache:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v7
        with:
          fetch-depth: 0
          filter: tree:0
      - uses: actions/cache@v6
        with:
          path: ${{ runner.temp }}/gage
          key: gage-${{ github.run_id }}
          restore-keys: gage-
      - uses: astral-sh/setup-uv@v10.4.2
      - run: uv tool install git+https://github.com/JACK-COM/gage
      - run: gage cache --prune
        env:
          GAGE_CACHE: ${{ runner.temp }}/gage
```

Each pull request then reads only its own commits and those since the last save. The cache grows by 50 to 110 MB per 100,000 commits, and `--prune` drops what an older Gage version, scope, or `.gitattributes` setting left behind. Every saved copy counts against GitHub's 10 GB cache limit per repository, so only this job saves, and only as often as its schedule.

### Gate one group of docs

To check only some docs, select them by front matter: `--where category=api` checks only docs whose front matter sets `category: api`. `gage scope --where category=api` previews the selection. A pull request can't slip a doc past the gate by changing its front matter or moving it. A change that removes the group's last doc fails unless you pass `--allow-empty`.

### GitHub's note limits

GitHub shows at most ten notes of each kind per step, and fifty per job. The job log always holds every flag.
