#!/bin/sh
set -eu
container=/usr/local/bin/container
run_id=${GITHUB_RUN_ID-}
sha=${GITHUB_SHA-}
ref=${GITHUB_REF-}
case "$run_id" in ''|*[!0-9]*) echo "invalid GITHUB_RUN_ID" >&2; exit 64;; esac
if [ "${#sha}" -ne 40 ]; then echo "invalid GITHUB_SHA" >&2; exit 64; fi
case "$sha" in *[!0-9a-f]*) echo "invalid GITHUB_SHA" >&2; exit 64;; esac
if [ "$ref" != refs/heads/main ]; then echo "invalid GITHUB_REF" >&2; exit 64; fi

work_root=/Users/Shared/opengym-gitea-runner/work
source_dir="$work_root/$run_id/source"
test "$source_dir" = "$work_root/$run_id/source"
suffix=$run_id
default=opengym-ci-default-$suffix
coach=opengym-ci-coach-$suffix
published=opengym-ci-published-$suffix

cleanup() {
  set +e
  for name in "$default" "$coach" "$published"; do
    "$container" delete --force "$name" >/dev/null 2>&1 || true
    "$container" image delete "$name" >/dev/null 2>&1 || true
  done
}
trap cleanup EXIT
trap 'exit 129' HUP
trap 'exit 130' INT
trap 'exit 143' TERM

test -d "$source_dir/api"
"$container" build --target default --tag "$default" "$source_dir/api"
"$container" build --target coach --tag "$coach" "$source_dir/api"
"$container" build --tag "$published" "$source_dir/api"

"$container" run --detach --name "$default" --env DATA_DIR=/data --publish 127.0.0.1:33000:3000 "$default"
i=0
until curl -fsS http://127.0.0.1:33000/api/config >/dev/null; do
  i=$((i + 1)); [ "$i" -lt 30 ] || exit 1; sleep 1
done
curl -fsS http://127.0.0.1:33000/api/config | grep -q '"invite_only"'
"$container" run --rm "$default" node -e 'import("@anthropic-ai/claude-agent-sdk").then(()=>process.exit(1),()=>process.exit(0))'
! "$container" run --rm "$default" codex --version
! "$container" run --rm "$default" bwrap --version
"$container" run --rm "$default" id coach

"$container" run --rm "$coach" node --input-type=module -e 'const {adapterFor}=await import("./coach/adapters/index.js");const r=await adapterFor("claude").check();if(!r.ok)throw new Error(r.error);console.log(r.version)'
"$container" run --rm "$coach" codex --version
"$container" run --rm "$coach" bwrap --version
test "$("$container" run --rm "$coach" stat -c '%U %a' /coach-auth)" = 'coach 700'

"$container" run --rm "$published" node -e 'import("@anthropic-ai/claude-agent-sdk").then(()=>process.exit(1),()=>process.exit(0))'
! "$container" run --rm "$published" codex --version
! "$container" run --rm "$published" bwrap --version
