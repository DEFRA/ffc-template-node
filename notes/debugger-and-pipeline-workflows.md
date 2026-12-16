# Debugger and Docker workflow notes

Updated: 2026-12-16

## Decisions

- The Node inspector must not start in the normal local development, test, or production workflows.
- Developers can opt in to debugging locally through the dedicated Docker Compose debug overlays.
- Host-published application and debugger ports bind to `127.0.0.1`, not all host interfaces.
- The pipeline image and local/test image use separate Dockerfiles.

## Dockerfiles

- [`../Dockerfile`](../Dockerfile) is for the pipeline/runtime image only. It has a single `production` stage, installs production dependencies with `npm ci --omit=dev`, copies the app, and runs `node app`. Its application port is `3023`.
- [`../localdev.Dockerfile`](../localdev.Dockerfile) is for local development and tests. Its `development` stage installs development dependencies, sets `PORT=3000`, and starts the non-debug container watcher.
- Local debugging uses explicit `start:debug:container` / `test:debug:container` scripts. The container inspector binds to the container interface so Compose forwarding works; Compose publishes it only on host loopback.

## Compose layering

Compose applies the files in order; later files add or override service settings.

| Workflow | Compose files | Result |
| --- | --- | --- |
| Local development | `docker-compose.yaml` plus the automatically loaded `docker-compose.override.yaml` | `localdev.Dockerfile`, `development` target, non-debug watcher, app on `127.0.0.1:3000` |
| Local app debugging | Base + override + `docker-compose.debug.yaml` | Uses the same local image, switches to the debug command, and publishes debugger port `9229` on host loopback |
| Standard tests / CI tests | `docker-compose.yaml` + `docker-compose.test.yaml` | `localdev.Dockerfile`, `development` target, `npm run test`; no debugger overlay |
| Test watch | Base + test + `docker-compose.test.watch.yaml` | Opt-in test watcher |
| Test debugging | Base + test + watch + `docker-compose.test.debug.yaml` | Opt-in Jest inspector, debugger port restricted to host loopback |

Debug and test overlays intentionally omit build context because they inherit the build configuration from their corresponding base/override file. The base Compose file targets `production`; local and test Compose files explicitly select the `development` target from `localdev.Dockerfile`.

## `fcp-common-pipeline` interaction

- The Docker build template defaults `dockerFilePath` to `Dockerfile`, changes into the application directory, then runs `az acr build` with that file. It does not build the local development Dockerfile.
- The Dockerfile's only/final stage is `production`, so the pipeline image contains production dependencies and starts `node app`.
- The pipeline test template combines `docker-compose.yaml` and `docker-compose.test.yaml`. It does not include the debug Compose files, so pipeline tests do not start the inspector.
- No `fcp-common-pipeline` changes were made; the service repository provides the Dockerfiles and Compose configuration consumed by it.

## Validation and handoff

- Static checks parsed the Compose YAML and verified production/local target selection and loopback port bindings. `git diff --check` passed.
- Docker was unavailable in the environment, so image builds, Docker Compose merged-config validation, and an actual pipeline run were not performed.
- At the time these notes were written, `localdev.Dockerfile` was untracked. It must be included in the repository commit for CI test jobs to find it. `new.Dockerfile` was also untracked and is not referenced by the Compose or pipeline configuration.
