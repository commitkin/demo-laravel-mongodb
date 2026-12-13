# Laravel and MongoDB Laravel’s whereNot test

[Laravel #62805](https://github.com/laravel/framework/pull/62805) changed how Eloquent forwards the short form of `whereNot`. The [existing test](https://github.com/mongodb/laravel-mongodb/blob/e1139ea4a503ed30bc5fd4eb76615244cb15cb28/tests/QueryTest.php#L161-L201) creates nine users. Three have the title `admin`. The query at line 185 should return the other six. With an explicit equality operator, the adapter compared each title to a literal document. Negating that comparison returned all nine.

## What ran

```
vendor/bin/phpunit --filter testWhereNot$ tests/QueryTest.php
```

The [consumer](https://github.com/commitkin/demo-laravel-mongodb/tree/4e1fbf5c1266391090cc3188aab75d2343626fc9) preserves the complete `src` and `tests` trees and PHPUnit configuration at [e1139ea4a503](https://github.com/mongodb/laravel-mongodb/commit/e1139ea4a503ed30bc5fd4eb76615244cb15cb28). The original package excludes tests from distribution archives, so this demo uses the Git sources. The test file SHA-256 is `0c3f028c6dd78ba8ef1bed3ed714b1ef4097f5ee670bde04575d6b691e4ac771`.

Upstream CI resolves dependencies dynamically. This historical fixture keeps the runtime requirements, Mockery, Testbench and PHPUnit, adds a direct dev requirement on Laravel 13.45.0 and omits unrelated development tools. It has a newly resolved Composer lock with 117 ZIPs. The historical version required allowing blocked packages for lock generation only. The initial resolution ran before the driver was built. Each comparison checks the actual platform requirements with the extension installed, disables Composer scripts and plugins and runs offline after preparation. Use this for isolated tests only.

The [producer](https://github.com/commitkin/demo-laravel-framework) contains exported distribution files from Laravel parent `1302ed1b6172f16f570d4e259232d54238e6c490` and change `67becb733665b9eaffbd6c8b6357718fa2e0e58b`. Normalizing timestamps before Composer archives each tree makes the ZIPs comparable. Commitkin uses v13.45.0 for both unversioned trees and verifies the installed files against each built ZIP. It also fingerprints the remaining 116 packages.

## Reproduce the local comparison and control

Run `bash demo/replay.sh` from this branch with Docker, Git and curl. The script uses the pinned consumer and Commitkin PHP adapter. Every attempt starts a fresh standalone MongoDB 8.0.17 on loopback inside a container with networking disabled. This covers one test on PHP 8.5.13, Composer 2.11.3, ext-mongodb 2.5.10 and PHPUnit 12.5.48. It omits the upstream replica set, coverage collection and full test matrix. PHPUnit reports the same deprecated XML schema warning throughout.

- [Separate local control](demo/evidence/candidate-with-fix.log) on Linux arm64. The [source-only patch](demo/source-only.patch) takes just `src/Eloquent/Builder.php` and `src/Query/Builder.php` from [MongoDB Laravel #3704](https://github.com/mongodb/laravel-mongodb/pull/3704) at `f2989adf3b1500c881ddc6f263f87d947f555c1e`. The new upstream test changes and workflow changes are excluded.
- [Published ZIP comparison](demo/evidence/releases.log) on the same local system. Updating only Laravel from 13.45.0 to 13.46.0 kept all other locked records identical. The parent and introducing change above isolate the cause independently of the release comparison.

- [Production comparison](demo/evidence/commitkin.log) on Linux amd64. The [App check](https://github.com/commitkin/demo-laravel-framework/pull/1/checks?check_run_id=151295565360) recorded a passing parent and two failures on the proposed merge. The candidate ZIP, dependency fingerprint and test file match the local control.
