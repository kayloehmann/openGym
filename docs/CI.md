# CI and forge ownership

This operational fork is authoritative at `kay/openGym` on the private Gitea instance. `kayloehmann/openGym` on GitHub is a downstream push mirror and never runs CI, writes refs, publishes packages, or accepts primary changes.

`.gitea/workflows/source-ci.yaml` is the pull-request and `main` source gate. Its five required jobs scan full Git history, enforce formatting and policy, and test the frontend, MCP server, API/generated assets, and exercise catalogue. These source checks do not claim Docker or Apple Container runtime equivalence.

`.gitea/workflows/trusted-container-smoke.yaml` is a separate post-main smoke test. Gitea schedules it on the existing Docker-only `macstudio-wave1` runner after every `main` push. The job sends a time-bound HMAC request to a loopback-only broker in Kay's active Mac Studio session; it does not receive a host shell. The broker accepts only the current public Gitea `main` SHA and executes a fixed infrastructure-owned Apple Container contract with `opengym-ci-broker-*` names. It never publishes, deploys, mounts NAS data, or uses application secrets. The response is bounded to 128 KiB, broker output to 64 KiB, the broker stops work after 20 minutes, and the Gitea job stops after 24 minutes. This post-main job is not a pull-request branch-protection check and never runs for pull requests.

The source policy job runs `git diff --check` across the complete pull-request diff and checks the pushed commit on `main`. Superseded runs for the same ref are cancelled, and every job has a timeout below the shared runner's 25-minute bound.

The fork has no tags or releases. It deliberately publishes no images, APKs, Pages site, or release artifacts; those remain upstream concerns. The retained `.github` funding and issue-template files are inert upstream metadata. Renovate opens Gitea pull requests without automerge.
