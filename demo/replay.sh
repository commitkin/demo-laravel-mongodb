#!/usr/bin/env bash
# Run from the repository root on the evidence branch with Docker, curl and git.
set -euo pipefail
consumer=4e1fbf5c1266391090cc3188aab75d2343626fc9
parent=1302ed1b6172f16f570d4e259232d54238e6c490
change=67becb733665b9eaffbd6c8b6357718fa2e0e58b
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
git archive --prefix=app/ "$consumer" > "$work/original.tar"
export GIT_INDEX_FILE="$work/index"
git read-tree "$consumer"
git apply --cached demo/source-only.patch
git archive --prefix=app/ "$(git write-tree)" > "$work/fixed.tar"
unset GIT_INDEX_FILE
docker build --iidfile "$work/image" - < demo/Dockerfile
image=$(cat "$work/image")
cd "$work"
curl -fsSL https://raw.githubusercontent.com/commitkin/commitkin/a56ac02871a2385b84f46f407b66c74b9882bd61/runner/assets/composer_suite.php -o suite.php
mkdir cache
common=(docker run --rm --cap-drop=ALL --security-opt=no-new-privileges --pids-limit=512 --memory=4g
  -v "$PWD/suite.php:/composer_suite.php:ro" --entrypoint php)
"${common[@]}" -v "$PWD/cache:/opt/commitkin/composer-cache" -v "$PWD/original.tar:/inputs/source.tar:ro" "$image" /composer_suite.php prepare composer.lock

for sha in "$parent" "$change"; do
  mkdir "$sha"
  curl -fsSL "https://codeload.github.com/laravel/framework/tar.gz/$sha" -o "$sha.tar.gz"
  "${common[@]}" --network=none -v "$PWD/$sha.tar.gz:/inputs/source.tar:ro" -v "$PWD/$sha:/output" \
    -e 'COMMITKIN_BUILD_SETUP=find . -exec touch -t 202612070000 {} +' "$image" /composer_suite.php build composer.json laravel/framework
done

attempt() {
  echo "Laravel $1 / consumer $2"
  status=0
  "${common[@]}" --network=none -v "$PWD/cache:/opt/commitkin/composer-cache" -v "$PWD/$1/change.zip:/inputs/change.zip:ro" \
    -v "$PWD/$2.tar:/inputs/source.tar:ro" -e CI=true -e 'COMMITKIN_SETUP=sh demo/setup.sh' \
    -e 'COMMITKIN_COMMAND=["vendor/bin/phpunit","--filter","testWhereNot$","tests/QueryTest.php"]' \
    "$image" /composer_suite.php test composer.lock laravel/framework 2>&1 | tee result.log || status=$?
  test "$status" = "$3"
  if [ "$status" = 1 ]; then
    grep -Fq 'Failed asserting that actual size 9 matches expected size 6.' result.log
    grep -Fq '/work/tests/QueryTest.php:186' result.log
  else
    grep -Fq 'Tests: 1, Assertions: 9' result.log
  fi
}
attempt "$parent" original 0
attempt "$change" original 1
attempt "$change" original 1
attempt "$change" fixed 0
