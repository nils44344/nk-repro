# gradle-java25-ubuntu2604

Reproduces `BUG! exception in phase 'semantic analysis' in source unit '_BuildScript_' Unsupported class file major version 69`
when an older Gradle wrapper runs on GitHub Actions `ubuntu-latest`, which now resolves to Ubuntu 26.04
(image `20261122.9.1`), where the default `java` is Temurin 25 (`openjdk version "25.0.5.1" 2026-11-17 LTS`).
On `ubuntu-24.04` (image `20261122.23.1`) the default is Temurin 17 (`17.0.21.1`).

Written 2026-11-30.

## What ran

- `project/`: a minimal Java project (`settings.gradle`, `build.gradle` with `plugins { id 'java' }`, one class).
- Job `prep` (ubuntu-24.04, JDK 17) generates a real Gradle 8.5 wrapper (`gradlew` + `gradle-wrapper.jar`) with the 8.5
  distribution and passes it on as an artifact.
- `run.sh <label> <gradle-version>` points `distributionUrl` at the version under test, prints the image version,
  every `JAVA_HOME_*`, `java -version`, then runs `./gradlew build --no-daemon --stacktrace`.
- No `actions/setup-java` unless the job name says so.

Workflow: `.github/workflows/gradle-java25-ubuntu2604.yml` (workflow_dispatch; input `set` = `full` or `patch`).

## Results

Run [46455517616](https://github.com/nils44344/nk-repro/actions/runs/46455517616) (`set=full`), 2026-11-30:

| Runner label | Default java | 8.5 | 8.10.2 | 8.14.3 | 8.14.8 | 9.0.0 | 9.1.0 | 9.9.3 |
|---|---|---|---|---|---|---|---|---|
| ubuntu-latest (26.04, 20261122.9.1) | 25.0.5.1 | FAIL | FAIL | FAIL | ok | ok | ok | ok |
| ubuntu-26.04 (20261122.9.1) | 25.0.5.1 | FAIL | FAIL | FAIL | ok | ok | ok | ok |
| ubuntu-24.04 (20261122.23.1) | 17.0.21.1 | ok | ok | ok | ok | ok | ok | ok |

FAIL = exit 1 with `Unsupported class file major version 69`; ok = `BUILD SUCCESSFUL`.

Fixes and variants on ubuntu-latest:

| Case | Gradle | java used | Result |
|---|---|---|---|
| actions/setup-java@v6 temurin 17 | 8.5 | 17.0.21.1 | ok |
| actions/setup-java@v6 temurin 17 | 8.14.3 | 17.0.21.1 | ok |
| actions/setup-java@v6 temurin 21 | 8.5 | 21.0.13.1 | ok |
| actions/setup-java@v6 temurin 21 | 8.14.3 | 21.0.13.1 | ok |
| `JAVA_HOME=$JAVA_HOME_17_X64` (preinstalled on the image) + PATH | 8.5 | 17.0.21.1 | ok |
| `java { toolchain { languageVersion = JavaLanguageVersion.of(17) } }` in build.gradle | 8.5 | 25.0.5.1 | FAIL (same error) |
| build.gradle.kts instead of build.gradle (settings.gradle still Groovy) | 8.5 | 25.0.5.1 | FAIL (same error, raised on settings.gradle) |

Run [46455980617](https://github.com/nils44344/nk-repro/actions/runs/46455980617) (`set=patch`), ubuntu-latest, default JDK 25:

| Gradle | 8.13 | 8.14 | 8.14.3 | 8.14.4 | 8.14.5 | 8.14.6 | 8.14.7 | 8.14.8 |
|---|---|---|---|---|---|---|---|---|
| Result | FAIL | FAIL | FAIL | ok | ok | ok | ok | ok |

Gradle's compatibility page (9.9.3 docs) lists Java 25 as supported for running Gradle from 9.1.0; the 8.14.4 release
notes list the backport "Improve Java 25 support in Gradle 8.14" (#36420). Here 8.14.4+ and 9.0.0 built this minimal
project on JDK 25; that is one tiny project, not a support claim.

Not tested: Android Gradle Plugin, Flutter, Kotlin DSL with a Kotlin `settings.gradle.kts`, Gradle 7.x, arm64 runners,
JDK 8 (the 24.04 image printed `JAVA_HOME_8_X64`; the 26.04 image printed 11, 17, 21 and 25 only).

## Files in out/

`results-<run>.txt` (one RESULT line per job) and per-job output (`cases-*.txt`, `setup-java-*.txt`, `variant-*.txt`,
`patch-*.txt`, `prep.txt`), cut from `gh run view <id> --log`.
