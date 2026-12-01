#!/bin/sh
set -eu
container=/usr/local/bin/container
source_dir=/Users/Shared/opengym-gitea-runner/work/$GITHUB_RUN_ID/source
suffix=$GITHUB_RUN_ID
default=opengym-ci-default-$suffix
coach=opengym-ci-coach-$suffix
published=opengym-ci-published-$suffix

test "$GITHUB_REF" = refs/heads/main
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

