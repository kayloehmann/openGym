# CI and forge ownership

This operational fork is authoritative at `kay/openGym` on the private Gitea instance. `kayloehmann/openGym` on GitHub is a downstream push mirror and never runs CI, writes refs, publishes packages, or accepts primary changes.

`.gitea/workflows/source-ci.yaml` is the pull-request and `main` source gate. Its five required jobs scan full Git history, enforce formatting and policy, and test the frontend, MCP server, API/generated assets, and exercise catalogue. These source checks do not claim Docker or Apple Container runtime equivalence.

`.gitea/workflows/trusted-container-smoke.yaml` is a separate post-main smoke test. It is manual-only and requires the offline, repository-scoped, ephemeral Apple runner procedure. It executes exactly one dynamically labelled host job against the current public Gitea `main` SHA, uses only `opengym-ci-*` Apple Container names, and never publishes, deploys, mounts NAS data, or uses application secrets. It is not a pull-request branch-protection check.

The source policy job runs `git diff --check` across the complete pull-request diff and checks the pushed commit on `main`. Superseded runs for the same ref are cancelled, and every job has a timeout below the shared runner's 25-minute bound.

The fork has no tags or releases. It deliberately publishes no images, APKs, Pages site, or release artifacts; those remain upstream concerns. The retained `.github` funding and issue-template files are inert upstream metadata. Renovate opens Gitea pull requests without automerge.
