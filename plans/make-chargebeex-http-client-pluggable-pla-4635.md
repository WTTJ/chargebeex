# Plan: Make chargebeex's HTTP client pluggable (PLA-4635)

**Created**: 2026-12-10
**Branch**: davidjulien/pla-4635-chargebeex-http-client (based on `origin/main`, the repo's default branch; `master` is stale at 0.9.0)
**Status**: approved
**Gherkin persistence**: plan-file-only

## Goal

Remove chargebeex's hard dependency on `:hackney` (PLA-4635, child of the PLA-4299 hackney migration). Ship a built-in `Chargebeex.Client.Req` adapter and make it the **default** HTTP client. `:req` becomes a regular dependency and `:hackney` becomes `optional: true`. Developers can still pick `Chargebeex.Client.Hackney` (kept, unmodified) by adding hackney to their own deps, or plug in their own module implementing `Chargebeex.ClientBehaviour`. Once a consumer such as welcome-accounts upgrades, chargebeex no longer pulls hackney into its dependency resolution.

## Approach stance (high-reversal-cost axes)

- **Default client: changed from Hackney to Req.** The user decided this explicitly on 2026-12-10 and it overrides the original brief's "don't change the default". Rationale: an optional dependency can't be the default without breaking consumers that don't depend on it, so the default must be the required dependency (Req).
- **No `wttj_http_client` dependency.** It's a private hex org package (`organization: "wttj"`, UNLICENSED) and chargebeex publishes to public hex.pm. The WttjHttpClient-backed adapter belongs in welcome-accounts as `Accounts.ChargebeexHttpClient`, mirroring `Accounts.TzdataHttpClient`. That's a separate follow-up and out of scope here (user decision).
- **`Chargebeex.Client.Hackney`: kept unmodified.** `git diff origin/main -- lib/chargebeex/client/hackney.ex` must stay empty. Any guard for a missing hackney lives in `Chargebeex.Client`.
- **Parity with Hackney covers redirects, retries and body decoding only.** The Req adapter sends `redirect: false` and `retry: false` by default and always sends `decode_body: false`.
- **Errors are opaque: `{:error, term()}`.** The Req adapter returns Req's exception unchanged (e.g. `{:error, %Req.TransportError{reason: :econnrefused}}`) and doesn't imitate hackney's bare atoms. Bare atoms aren't real parity (the reason vocabularies differ), they lose information, and they split errors into two shapes. Opaque errors also match `WttjHttpClientBehaviour`'s contract. A chargebeex-owned normalized error type is a follow-up (see Risks). User decision on 2026-12-10.
- **Known, documented differences from hackney:**
  - Response header names are lowercased.
  - Req adds `user-agent` and `accept-encoding` headers and transparently decompresses.
  - Timeouts are Req/Finch defaults, which we deliberately keep and make tunable via config.
  - Error reasons are Req exception structs, not hackney atoms.
- **Option precedence** for every request, lowest to highest:
  1. adapter defaults (`redirect: false`, `retry: false`)
  2. `config :chargebeex, Chargebeex.Client.Req, opts`, read at call time; overrides key by key
  3. request-owned keys `method`, `url`, `body` and `decode_body: false`; these are never overridable

  Configured `headers` (a map or a list of tuples) are normalized to `[{name, value}]`, any name that clashes case-insensitively with a request header is dropped, and the rest are prepended. A request header always wins. The request-shaping config keys `auth`, `json`, `form`, `form_multipart`, `params` and `base_url` are removed before merging and documented as unsupported, so Authorization and the body can't be overridden.
- **Req range `~> 0.7`.** That's the latest line (0.7.5), it's what welcome-accounts locks, it's `wttj_http_client`'s floor, and it's the only line we test.
- **Versioning: release-please, no manual bump.** The breaking commit is `feat!:` with a `Release-As: 0.11.0` footer. The repo squash-merges with `COMMIT_MESSAGES` as the squash body, so the footer survives. It is also repeated in the PR body. `mix.exs` version and `CHANGELOG.md` are left to the release PR. **Not chosen:** splitting into a non-breaking release of Slice 1 first. One PR per the ticket; the reviewer can still ask for the split.
- **Scope:** growthbook, wttj_feature_flags, PLA-1970 and the welcome-accounts follow-up are not touched.

## Acceptance Criteria

- [ ] AC1: `Chargebeex.Client.Req` implements `Chargebeex.ClientBehaviour`. `get/3` and `post/3` return `{:ok, status, [{name, value}], raw_binary_body}` for every completed HTTP exchange, whatever the status code. In that tuple:
  - an empty body is `""`;
  - a header with N values yields N `{name, value}` pairs;
  - the request URL (including bracketed query keys) and POST body reach the server unchanged.
- [ ] AC2: Any Req failure is returned unchanged as `{:error, exception}` (e.g. `{:error, %Req.TransportError{reason: :econnrefused}}`) and doesn't raise. `Chargebeex.ClientBehaviour` callbacks admit `{:error, term()}`.
- [ ] AC3: By default, for both GET and POST, the Req adapter neither follows redirects nor retries. Options from `config :chargebeex, Chargebeex.Client.Req` override those defaults key by key and are read at call time. Configured `headers` (map or list) are added to the request headers, and a request header wins on a name clash. The keys `auth`, `json`, `form`, `form_multipart`, `params` and `base_url` are ignored. `decode_body` is always `false`.
- [ ] AC4: When `:http_client` isn't configured, both `Chargebeex.Client.get/3` and `post/3` are served by `Chargebeex.Client.Req`. A configured custom `Chargebeex.ClientBehaviour` module is used instead when set.
- [ ] AC5: `mix.exs` declares `{:hackney, "~> 1.18 or ~> 4.0", optional: true}` and a non-optional `{:req, "~> 0.7"}`. `lib/chargebeex/client/hackney.ex` is byte-identical to `origin/main` (checked by command).
- [ ] AC6: `scripts/verify_consumer_deps.sh` builds throwaway consumer projects against the working tree and passes, and it runs as a CI job. It checks three cases:
  - (a) a consumer with no hackney resolves deps without hackney, compiles with exit 0, and emits no hackney-related warning;
  - (b) a consumer declaring hackney and `http_client: Chargebeex.Client.Hackney` compiles;
  - (c) a consumer selecting the Hackney client without hackney gets an error naming the missing `{:hackney, ...}` dependency.
- [ ] AC7: The README Configuration section documents:
  - Req as the default;
  - Req option overrides and their precedence;
  - opting into Hackney (exact dep line plus config);
  - a custom module example that compiles against `Chargebeex.ClientBehaviour`;
  - an "Upgrading to 0.11" note listing the known differences;
  - an installation snippet reading `~> 0.11`.

  `Chargebeex.Client.Req` appears in the ExDoc "Client" group.

## Slices

### Slice 1: Built-in Req adapter

**Depends-on:** none
**Files:** `mix.exs`, `mix.lock`, `lib/chargebeex/client/req.ex`, `lib/chargebeex/client/client_behaviour.ex`, `test/chargebeex/client/req_test.exs`, `test/chargebeex/client/req_config_test.exs`, `config/test.exs`

**Behavior:**

```gherkin
Feature: Req HTTP client adapter

  Scenario: Successful GET returns status, headers and the raw body
    # Still passes if: the adapter drops a request header other than the one asserted
    Given a Chargebee endpoint that answers 200 with an application/json body and a "x-request-id" header
    When the Req adapter performs a GET with an Authorization header
    Then it returns ok with status 200, the "x-request-id" header as a name/value pair, and the body as the undecoded JSON string
    And the endpoint received the Authorization header

  Scenario: POST forwards the encoded form body
    # Still passes if: the adapter sends an extra user-agent header
    Given a Chargebee endpoint that records the received body
    When the Req adapter performs a POST with body "name=foo" and a form content-type header
    Then the endpoint receives "name=foo" with the form content-type
    And the adapter returns ok with status 200

  Scenario: Nested query parameters are sent unchanged
    # Still passes if: the adapter adds a user-agent header
    Given a Chargebee endpoint that records the received query string
    When the Req adapter performs a GET on a URL ending in "?email[is]=a%2Bb%40x.com"
    Then the endpoint received the query string "email[is]=a%2Bb%40x.com"

  Scenario: Error status is returned, not raised
    # Still passes if: the adapter lowercases response header names
    Given a Chargebee endpoint that answers 404 with a JSON error body
    When the Req adapter performs a GET
    Then it returns ok with status 404 and the raw error body

  Scenario: Empty response body is returned as an empty string
    # Still passes if: the adapter drops response headers on a 204
    Given a Chargebee endpoint that answers 204 with no body
    When the Req adapter performs a GET
    Then it returns ok with status 204 and the body ""

  Scenario: A response header with several values yields one pair per value
    # Still passes if: the adapter reorders unrelated headers
    Given a Chargebee endpoint that answers 200 with two "set-cookie" values "a=1" and "b=2"
    When the Req adapter performs a GET
    Then the returned headers contain {"set-cookie", "a=1"} and {"set-cookie", "b=2"}

  Scenario Outline: Redirects and server errors are returned as-is for <method>
    # Still passes if: the adapter follows redirects only for PUT requests
    Given a Chargebee endpoint that answers <status> and counts its calls
    When the Req adapter performs a <method>
    Then it returns ok with status <status>
    And the endpoint was called exactly once

    Examples:
      | method | status |
      | GET    | 302    |
      | GET    | 503    |
      | POST   | 302    |
      | POST   | 503    |

  Scenario: Transport failure is returned as an error
    # Still passes if: the adapter logs the failure before returning it
    Given a Chargebee endpoint whose connection is refused
    When the Req adapter performs a GET
    Then it returns {:error, %Req.TransportError{reason: :econnrefused}} and does not raise

  Scenario: A configured option overrides an adapter default
    # Still passes if: the adapter ignores a configured receive_timeout
    Given the Req adapter is configured with "redirect: true"
    And a Chargebee endpoint that answers 302 with a same-origin location answering 200
    When the Req adapter performs a GET
    Then it returns ok with status 200

  Scenario Outline: Configured headers are added to the request headers (<shape>)
    # Still passes if: the adapter reads configured headers from a differently named key in the same config
    Given the Req adapter is configured with the header "x-team: a" given as a <shape>
    And a Chargebee endpoint that records its received headers
    When the Req adapter performs a GET with an Authorization header
    Then the endpoint received both the Authorization header and the "x-team" header

    Examples:
      | shape |
      | list  |
      | map   |

  Scenario: A configured header cannot replace a request header
    # Still passes if: the adapter also drops configured headers that differ only in value from other configured headers
    Given the Req adapter is configured with the header "authorization: Bearer hijack" and "auth: {:bearer, \"x\"}"
    And a Chargebee endpoint that records its received headers
    When the Req adapter performs a GET with the Authorization header "Basic abc"
    Then the endpoint received exactly one Authorization header, with value "Basic abc"

  Scenario: A configured decode_body cannot turn on body decoding
    # Still passes if: the adapter ignores a configured url as well
    Given the Req adapter is configured with "decode_body: true"
    And a Chargebee endpoint that answers 200 with an application/json body
    When the Req adapter performs a GET
    Then the body is returned as the undecoded JSON string
```

**Steps:**

#### Step 1.1: Req adapter performs GET/POST and returns the behaviour tuple

**Complexity**: standard
**IMPLEMENT**:
- Add `{:req, "~> 0.7"}` to deps.
- Create `Chargebeex.Client.Req` (`@behaviour Chargebeex.ClientBehaviour`, `@impl` on `get/3` and `post/3`, both through one private `request/4`). Build the options per the stance:
  1. Start from the defaults `[redirect: false, retry: false]`.
  2. `Keyword.merge` the result of `Application.get_env(:chargebeex, Chargebeex.Client.Req, [])`, after removing `headers`.
  3. Remove `auth`, `json`, `form`, `form_multipart`, `params` and `base_url` from the config.
  4. Set `method`, `url`, `body` and `decode_body: false`. An empty-string body is sent as no body.
  5. Normalize the configured headers (map or list) to `[{name, value}]`, drop any whose lowercase name matches a request header, then prepend them to the request headers.
- Flatten `resp.headers` (a map of name to list of values) into one `{name, value}` pair per value.
- In `config/test.exs`, set `config :chargebeex, Chargebeex.Client.Req, plug: {Req.Test, Chargebeex.Client.Req}`.

**TEST**: Put these in `test/chargebeex/client/req_test.exs` (`async: true`, `Req.Test.stub/2` with a call counter via `send(self(), ...)` where needed): successful GET, POST body, nested query, error status, empty body, multi-value header, and the redirect/5xx outline for GET and POST. JSON stubs use `Req.Test.json/2`, so the content-type is `application/json` and the no-decode assertions have teeth. Put the config scenarios in `test/chargebeex/client/req_config_test.exs` (`async: false`). It saves the env with `Application.fetch_env/2`, sets config that **keeps** the `plug:` key, and restores the env in `on_exit`. Full suite green.
**REFACTOR**: Small private helpers for option building and header flattening; no get/post duplication.
**Files**: `mix.exs`, `mix.lock`, `lib/chargebeex/client/req.ex`, `test/chargebeex/client/req_test.exs`, `test/chargebeex/client/req_config_test.exs`, `config/test.exs`
**Covers**: AC1, AC3
**Commit**: `feat(client): add Chargebeex.Client.Req adapter`

#### Step 1.2: Transport failures return `{:error, reason}`, and the behaviour admits it

**Complexity**: standard
**IMPLEMENT**:
- Return `{:error, exception}` from `Req.request/1` unchanged.
- Widen both callbacks in `Chargebeex.ClientBehaviour` to `... | {:error, term()}`. This is additive and non-breaking.

**TEST**: Stub with `Req.Test.transport_error(conn, :econnrefused)` and assert `{:error, %Req.TransportError{reason: :econnrefused}}` with no raise. Full suite green.
**REFACTOR**: Write the `@moduledoc`: defaults, config key and precedence, the known differences from hackney, and the note that `Chargebeex.Client` doesn't yet handle `{:error, _}` (pre-existing). Add `@spec`s.
**Files**: `lib/chargebeex/client/req.ex`, `lib/chargebeex/client/client_behaviour.ex`, `test/chargebeex/client/req_test.exs`
**Covers**: AC2
**Commit**: `feat(client): return transport errors from Req adapter`

### Slice 2: Req as default client, hackney optional

**Depends-on:** 1
**Files:** `lib/chargebeex/client.ex`, `test/chargebeex/client_default_test.exs`, `mix.exs`, `mix.lock`, `scripts/verify_consumer_deps.sh`, `.github/workflows/ci.yml`

**Behavior:**

```gherkin
Feature: Default and pluggable HTTP client

  Scenario Outline: Requests use Req when no client is configured (<operation>)
    # Still passes if: a configured custom client is ignored
    Given no HTTP client is configured for chargebeex
    And a Chargebee endpoint expecting exactly one request and answering 200 with a customer JSON body
    When a customer is <operation> through chargebeex
    Then the endpoint received the request
    And the decoded customer is returned

    Examples:
      | operation |
      | retrieved |
      | created   |

  Scenario: A configured custom client is used instead of the default
    # Still passes if: the default client is Hackney instead of Req
    Given a custom module implementing the chargebeex client behaviour is configured
    When a customer is retrieved through chargebeex
    Then the custom module receives the request and its response is returned

  Scenario: A consumer without hackney does not resolve hackney
    # Still passes if: the consumer adds an unrelated dependency that does not use hackney
    Given a fresh consumer project depending only on chargebeex
    When its dependencies are fetched and compiled
    Then dependency resolution includes req and does not include hackney
    And compilation succeeds without hackney-related warnings

  Scenario: A consumer that declares hackney can select the Hackney client
    # Still passes if: the consumer's resolution also includes req
    Given a consumer depending on chargebeex and hackney with the Hackney client selected
    When its dependencies are fetched and compiled
    Then compilation succeeds and hackney is resolved

  Scenario: Selecting the Hackney client without hackney explains the fix
    # Still passes if: the error is raised as a different exception type
    Given a consumer without hackney that selects the Hackney client
    When it makes a chargebeex request
    Then it fails with a message naming the missing hackney dependency to add
```

**Steps:**

#### Step 2.1: Default `http_client` to `Chargebeex.Client.Req`

**Complexity**: standard
**IMPLEMENT**: Change the default in `Chargebeex.Client.http_client/0` from `Chargebeex.Client.Hackney` to `Chargebeex.Client.Req`.
**TEST**: Create the new module `test/chargebeex/client_default_test.exs` (`use ExUnit.Case, async: false`). It saves `:http_client` with `Application.fetch_env/2`, deletes it, and restores it in `on_exit`. It uses `Req.Test.expect/3` plus `Req.Test.verify_on_exit!/1` so the test fails unless Req served the request. Cover both GET (`Chargebeex.Customer.retrieve/1`) and POST (`Chargebeex.Customer.create/1`). The existing Hammox-mock tests cover the custom-client scenario and must stay green. Full suite green.
**REFACTOR**: Extract the env save/restore into a small setup helper in the module.
**Files**: `lib/chargebeex/client.ex`, `test/chargebeex/client_default_test.exs`
**Covers**: AC4
**Commit**: `feat!: default HTTP client to Req`. The body is the upgrade note (what changed, what stays the same, known differences, how to opt back into Hackney). Footer: `Release-As: 0.11.0`.

#### Step 2.2: Make hackney optional, guard a missing hackney, verify consumers

**Complexity**: standard
**IMPLEMENT**:
- Change hackney to `{:hackney, "~> 1.18 or ~> 4.0", optional: true}` and run `mix deps.get`.
- In `Chargebeex.Client.http_client/0`, when the resolved module is `Chargebeex.Client.Hackney` and `Code.ensure_loaded?(:hackney)` is false, raise an `ArgumentError`. Its message says to add `{:hackney, "~> 1.18 or ~> 4.0"}` to deps or remove the `http_client` setting.
- Add `scripts/verify_consumer_deps.sh`. In a temp dir it generates consumers (a), (b) and (c) from AC6 with `{:chargebeex, path: <repo>}`, then runs `mix deps.get && mix compile 2>&1`. It asserts:
  - (a): no `"hackney"` in `mix.lock`, `"req"` present, exit 0, and no output line matching `hackney`;
  - (b): exit 0 and `"hackney"` in the lock;
  - (c): with dummy `namespace`/`api_key` config, `mix run -e 'Chargebeex.Customer.retrieve("x")'` exits non-zero and its output contains the guard message text `{:hackney, "~> 1.18 or ~> 4.0"}`.
- Also extract the README's fenced custom-module example (between `<!-- custom-client-example -->` markers) into consumer (a), so it is compile-checked in CI. The markers are added in Slice 3; until then the script skips the extraction when the markers are absent.
- Add a `consumer-deps` job to `.github/workflows/ci.yml` that runs the script on the latest matrix pair (Elixir 1.20 / OTP 29).

**TEST**: Run the script locally (exit 0) and `git diff origin/main -- lib/chargebeex/client/hackney.ex` (empty). Full suite green. **Gate:** if consumer (a) shows a hackney undefined-module warning that can't be silenced without editing `hackney.ex`, stop and escalate to the user before relaxing the "unmodified" constraint.
**REFACTOR**: Keep the script POSIX-friendly with a `set -euo pipefail` header and one function per consumer case.
**Files**: `mix.exs`, `mix.lock`, `lib/chargebeex/client.ex`, `scripts/verify_consumer_deps.sh`, `.github/workflows/ci.yml`
**Covers**: AC5, AC6
**Commit**: `feat(deps): make hackney an optional dependency`

### Slice 3: Documentation

**Depends-on:** 2
**Files:** `README.md`, `mix.exs`, `scripts/verify_consumer_deps.sh`

**Behavior:**

```gherkin
Feature: HTTP client documentation

  Scenario: README explains how to choose the HTTP client
    # Still passes if: the wording of the Req default sentence changes while still naming Req as the default
    Given a developer reads the Configuration section of the README
    Then it states Req is the default client and how to pass Req options and their precedence
    And it shows the exact hackney dependency line and the config to select the Hackney client
    And it shows a custom module implementing the client behaviour that compiles
    And it has an "Upgrading to 0.11" note listing the differences from hackney
```

**Steps:**

#### Step 3.1: Document HTTP client configuration

**Complexity**: trivial
**IMPLEMENT**:
- Add a `### HTTP client` subsection under Configuration in `README.md`, covering the default, Req options and precedence, Hackney opt-in, and a custom module example. Include a single snippet that shows `http_client:` and the `Chargebeex.Client.Req` keyword side by side.
- Add an `## Upgrading to 0.11` section listing what changed, what stays the same, the known differences (lowercase response headers, user-agent/compression, timeouts with a `receive_timeout` snippet, error reasons) and the Hackney opt-back.
- Change the installation snippet to `~> 0.11`.
- Add `Chargebeex.Client.Req` to `groups_for_modules` Client in `mix.exs`.

**TEST**: Wrap the custom-module example in `<!-- custom-client-example -->` markers so `scripts/verify_consumer_deps.sh` compiles it (run the script: exit 0). `mix docs` builds without warnings for the new module. `grep -n 'Chargebeex.Client.Req\|{:hackney, "~> 1.18 or ~> 4.0"}\|@behaviour Chargebeex.ClientBehaviour\|## Upgrading to 0.11' README.md` returns all four. Full suite green.
**REFACTOR**: Keep wording consistent ("HTTP client", "adapter").
**Files**: `README.md`, `mix.exs`, `scripts/verify_consumer_deps.sh`
**Covers**: AC7
**Commit**: `docs: document HTTP client selection and upgrade notes`

## Parallelization

```mermaid
graph TD
  S1[Slice 1: Req adapter] --> S2[Slice 2: Req default + hackney optional]
  S2 --> S3[Slice 3: Documentation]
```

| Wave | Slices (parallel) |
|------|-------------------|
| 1 | 1 |
| 2 | 2 |
| 3 | 3 |

The slices are serial on purpose: all three touch `mix.exs`/`mix.lock`.

## Complexity Classification

| Rating | Criteria | Review depth |
|--------|----------|--------------|
| `trivial` | Single-file rename, config change, typo fix, documentation-only | Skip inline review; covered by final `/code-review` |
| `standard` | New function, test, module, or behavioral change within existing patterns | Spec-compliance + relevant quality agents |
| `complex` | Architectural change, security-sensitive, cross-cutting concern, new abstraction | Full agent suite including opus-tier agents |

## Pre-PR Quality Gate

- [ ] All tests pass (`mix test`)
- [ ] `mix format --check-formatted`
- [ ] `mix credo`
- [ ] `scripts/verify_consumer_deps.sh` exits 0
- [ ] `git diff origin/main -- lib/chargebeex/client/hackney.ex` is empty
- [ ] `/dev-team:code-review` passes
- [ ] Documentation updated (README, ExDoc group)
- [ ] All commits are conventional (`commit-check` CI uses commitizen)
- [ ] PR body repeats the `Release-As: 0.11.0` footer and the breaking-change note

## Skipped (low value)

| Finding | Rationale (one line) |
|---|---|
| Unit tests for `Chargebeex.Client.Hackney` | Module must stay unmodified; its pass-through is exercised by consumer (b) in the verify script. |
| ExUnit test asserting `optional: true` in `Mix.Project.config()` | It just repeats `mix.exs`. Consumer (a) in the CI verify job is the behavioral guard. |

## Risks & Open Questions

- **Breaking change for some public users.** Users on a `~> 0.10` constraint upgrade to Req on a routine `mix deps.update`. Users who explicitly set the Hackney client without declaring hackney get the new actionable error. Mitigation: `feat!:` with the upgrade note in the commit body (which feeds the CHANGELOG), the README "Upgrading to 0.11" section, and `Release-As: 0.11.0`.
- **`Release-As` vs 1.0.0.** If the team would rather go to 1.0.0, drop the footer from the commit and the PR body before merge. The README "Upgrading to 0.11" heading and the `~> 0.11` snippet would then need the same change.
- **Pre-existing: `Chargebeex.Client` doesn't handle `{:error, reason}`.** Any adapter's transport error raises `CaseClauseError` at the public API, so AC2 holds at the adapter boundary only. This is unchanged by this PR and documented in the Req moduledoc. **Follow-up ticket:** have `Chargebeex.Client` return errors instead of crashing, normalized into a chargebeex-owned exception (e.g. `%Chargebeex.HTTPError{reason: term(), client: module}`) that works across Hackney, Req and custom adapters. This changes the public error contract, so it's out of scope here.
- **Timeouts differ from hackney.** Req/Finch defaults are kept on purpose. They're documented and tunable via `config :chargebeex, Chargebeex.Client.Req, receive_timeout: ...`.
- **Config passes through to Req's 0.x options.** Supported keys follow the installed Req version, and the README says so.
- **Verify job needs network.** It runs `mix deps.get` against hex.pm in CI, the same as the existing build job.
- **No `/specs` artifacts.** The ticket brief plus user decisions on 2026-12-10 (Req adapter instead of wttj_http_client; Req as default) serve as the spec.
- **Follow-up outside this repo:** welcome-accounts bumps chargebeex and adds `Accounts.ChargebeexHttpClient` (a `Chargebeex.ClientBehaviour` backed by `WttjHttpClient`, mirroring `Accounts.TzdataHttpClient`), or relies on the Req default. hackney will remain there via `httpoison` and `growthbook` regardless; those are out of scope.

## Plan Review Summary

Plan tier: complex (3 waves; non-default stance on the default client). Reviewers: Acceptance, Design, Strategic, UX, Parallelization (all 5).

| Reviewer | Round 1 | Round 2 |
|---|---|---|
| Parallelization | approve (fully serial, no collisions) | not re-run |
| UX | approve with 2 warnings | not re-run |
| Design | needs-revision (3 warnings, 0 blockers) | not re-run (no blockers) |
| Strategic | needs-revision (4 warnings, 0 blockers) | not re-run (no blockers) |
| Acceptance | needs-revision (2 blockers) | needs-revision (0 blockers, 3 warnings), all addressed afterwards |

**Resolved blocker**: Slice 1 - AC3 config merge precedence undefined (headers clobber hazard)
**Resolved blocker**: Slice 2 - default-client test used an async: false describe inside an async module (env race)

Warnings addressed in the plan:
- Explicit option precedence; header normalization and clash rule; request-shaping config keys ignored.
- Behaviour typespec widened to `{:error, term()}`. Errors are opaque Req exceptions after a post-review user decision; no hackney-shape claim.
- Req range raised to `~> 0.7` (the tested line).
- Actionable error when Hackney is selected without hackney (guard in `Chargebeex.Client`, `hackney.ex` untouched).
- Committed consumer-verification script plus CI job (AC6), with the README example compile-checked.
- POST and edge-case scenarios; killer falsifiers fixed; same-origin redirect.
- Concrete "Upgrading to 0.11" note (timeouts, header casing, user-agent/compression, error reasons) that is also the `feat!:` commit body.
- `Release-As` footer survives the squash merge (repo uses COMMIT_MESSAGES) and is repeated in the PR body.

Accepted / not acted on:
- Strategic: splitting into a non-breaking Slice 1 release first. Not chosen; one PR per the ticket, which the PR reviewer can revisit.
- Acceptance: an ExUnit test of the hackney guard via an extracted pure function. Covered by CI consumer (c) instead.

## Approval

Approved by the user on 2026-12-10 after a review discussion that switched errors to opaque `{:error, exception}`.

## Build Progress

### Slices (grouped by wave)

#### Wave 1
- [ ] Slice 1: Built-in Req adapter
  - [ ] Step 1.1: Req adapter performs GET/POST and returns the behaviour tuple
  - [ ] Step 1.2: Transport failures return `{:error, reason}`, and the behaviour admits it

#### Wave 2
- [ ] Slice 2: Req as default client, hackney optional
  - [ ] Step 2.1: Default `http_client` to `Chargebeex.Client.Req`
  - [ ] Step 2.2: Make hackney optional, guard a missing hackney, verify consumers

#### Wave 3
- [ ] Slice 3: Documentation
  - [ ] Step 3.1: Document HTTP client configuration
