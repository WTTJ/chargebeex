# Changelog

## [0.11.2](https://github.com/WTTJ/chargebeex/compare/0.11.1...0.11.2) (2026-12-21)


### Chores

* **deps:** lock file maintenance [mix] (mix.exs) ([fb42ab0](https://github.com/WTTJ/chargebeex/commit/fb42ab0aaf66b299f7f1c0e2aeecbdb3a1b7c06f))

## [0.11.1](https://github.com/WTTJ/chargebeex/compare/0.11.0...0.11.1) (2026-12-18)


### Chores

* **deps:** lock file maintenance [mix] (mix.exs) ([96a3800](https://github.com/WTTJ/chargebeex/commit/96a3800c876822f16d9dbda41d950b6aa6e1deb8))
* **deps:** update [.github/workflows] erlang/otp (29.1.3 → 29.2) ([1b150e2](https://github.com/WTTJ/chargebeex/commit/1b150e2d199f99a2ac630b8e9fd1e94e8e0ebe95))
* **deps:** update [asdf] erlang (29.1.3 → 29.2) ([b9043b6](https://github.com/WTTJ/chargebeex/commit/b9043b6c0f9467317d1784630db45aabddde5588))
* **deps:** update [mix] plug (1.20.4 → 1.20.5) ([cfd6f9e](https://github.com/WTTJ/chargebeex/commit/cfd6f9e88ae6c36085352f7045b2931f82eed561))

## [0.11.0](https://github.com/WTTJ/chargebeex/compare/0.10.4...0.11.0) (2026-12-10)


### ⚠ BREAKING CHANGES

* **client:** the default HTTP client is now Req instead of hackney, and hackney is an optional dependency. Applications that set `config :chargebeex, http_client: Chargebeex.Client.Hackney` must add {:hackney, "~> 4.0"} to their own dependencies. With Req, response header names are lowercased, timeouts are Req's defaults, and transport failures are Req exceptions instead of hackney's bare reasons.

### Features

* **client:** make the HTTP client pluggable and default to Req [PLA-4635] ([0d994b2](https://github.com/WTTJ/chargebeex/commit/0d994b2f918c8754dc27a97bb9d9785d45fb7433))


### Chores

* **deps:** lock file maintenance [mix] (mix.exs) ([5eca2ef](https://github.com/WTTJ/chargebeex/commit/5eca2efa0642f9e9fc642e7b15f334c94c7face5))
* **deps:** update commitizen/commitizen docker tag to v4.20.1 ([851b664](https://github.com/WTTJ/chargebeex/commit/851b664e84bb702c53894827f1ead751059aaeca))

## [0.10.4](https://github.com/WTTJ/chargebeex/compare/0.10.3...0.10.4) (2026-11-30)


### Chores

* **deps:** lock file maintenance [mix] (mix.exs) ([3a2f4f6](https://github.com/WTTJ/chargebeex/commit/3a2f4f6f6bfbe702188774d465332c89d0722fdb))
* **deps:** lock file maintenance [mix] (mix.exs) ([cef342f](https://github.com/WTTJ/chargebeex/commit/cef342f27eccab754336d869f968bd6462d9a8c9))
* **deps:** update [.github/workflows] elixir-lang/elixir (1.17.2 → v1.20.5) ([cbc7be0](https://github.com/WTTJ/chargebeex/commit/cbc7be0597ec9c7ffbebeca3d26568049883aada))
* **deps:** update [asdf] elixir (1.20.4 → 1.20.5) ([a7114d6](https://github.com/WTTJ/chargebeex/commit/a7114d699f8915205e9053ff44b49faccc41ed9f))
* **deps:** update [mix] ex_doc (0.40.4 → 0.40.5) ([4bbf187](https://github.com/WTTJ/chargebeex/commit/4bbf1871c80bce91baffd3069c2134559f4fa06f))
* **deps:** update [mix] plug (1.20.3 → 1.20.4) [security] ([a9724a5](https://github.com/WTTJ/chargebeex/commit/a9724a574ecbb9719f624db7e57e12a0a8a19ae5))
* **deps:** update commitizen/commitizen docker tag to v4.19.4 ([076762f](https://github.com/WTTJ/chargebeex/commit/076762fadf216de54c6f7e595f9cb9573c794fd3))
* **deps:** update elixir patch updates ([9578265](https://github.com/WTTJ/chargebeex/commit/9578265f8ddeea4a10e8b5616dd1ef35b6d5a982))

## [0.10.3](https://github.com/WTTJ/chargebeex/compare/0.10.2...0.10.3) (2026-11-05)


### Chores

* **deps:** lock file maintenance [mix] (mix.exs) ([59d5a9c](https://github.com/WTTJ/chargebeex/commit/59d5a9cbedf912611c34c313b3fa0abcb423681d))
* **deps:** update [mix] hackney (4.8.7 → 4.9.0) [security] ([016c204](https://github.com/WTTJ/chargebeex/commit/016c204ade09d5518a12f74e38438db89c92a41b))
* **deps:** update commitizen/commitizen docker tag to v4.19.3 ([428d625](https://github.com/WTTJ/chargebeex/commit/428d6253f30df28beda7f792d40b6f2179ab9072))

## [0.10.2](https://github.com/WTTJ/chargebeex/compare/0.10.1...0.10.2) (2026-10-22)


### Chores

* **deps:** lock file maintenance [mix] (mix.exs) ([ffe4724](https://github.com/WTTJ/chargebeex/commit/ffe47241af800adb9cc6c139134b3f80300f1911))
* **deps:** update commitizen/commitizen docker tag to v4.19.2 ([89eca05](https://github.com/WTTJ/chargebeex/commit/89eca0522848982314301043c99e9c813aa17a50))
* **deps:** update minor updates ([#265](https://github.com/WTTJ/chargebeex/issues/265)) ([c3f53cb](https://github.com/WTTJ/chargebeex/commit/c3f53cbe1553ba825c42ecdb9b94bec10444049b))

## [0.10.1](https://github.com/WTTJ/chargebeex/compare/0.10.0...0.10.1) (2026-10-01)


### Chores

* **deps:** lock file maintenance [mix] (mix.exs) ([c46daa2](https://github.com/WTTJ/chargebeex/commit/c46daa2a8a36afa2b7dbbc3c4c2b552bf3d0b04d))
* **deps:** update commitizen/commitizen docker tag to v4.19.0 ([0c804aa](https://github.com/WTTJ/chargebeex/commit/0c804aa77d9b271d4417145164476f9400b88b51))

## [0.10.0](https://github.com/WTTJ/chargebeex/compare/0.9.2...0.10.0) (2026-09-22)


### Features

* add `delete/1` to `Subscription` ([319a9ef](https://github.com/WTTJ/chargebeex/commit/319a9ef2ad444ad881e83808a4e8a4b17f0e935c))


### Chores

* **deps:** lock file maintenance [mix] (mix.exs) ([bac7f30](https://github.com/WTTJ/chargebeex/commit/bac7f301fd5d19a4ad5ed057431b03dc4b512f22))
* **deps:** lock file maintenance [mix] (mix.exs) ([9687a09](https://github.com/WTTJ/chargebeex/commit/9687a09ae1c9bebc48ee2e4bbcabdec6f3fc80c9))
* **deps:** update commitizen/commitizen docker tag to v4.18.1 ([5173a54](https://github.com/WTTJ/chargebeex/commit/5173a542e23812f2769aa846854c5cd280109eae))
* **deps:** update commitizen/commitizen docker tag to v4.18.1 ([863ec9f](https://github.com/WTTJ/chargebeex/commit/863ec9f1d707c4044089969713ffa9b1a432a185))

## [0.9.2](https://github.com/WTTJ/chargebeex/compare/0.9.1...0.9.2) (2026-09-15)


### Bug Fixes

* **ci:** inline commit-check job instead of calling private reusable workflow [PLA-2794] ([8fce36d](https://github.com/WTTJ/chargebeex/commit/8fce36ddd84505690cf4c2c5d9333da1417be727))


### Chores

* bump erlang and elixir versions [PLA-2791] ([a323e6d](https://github.com/WTTJ/chargebeex/commit/a323e6d3d05fe9593df17f2101bf0c5454700986))
* **deps:** lock file maintenance [mix] (mix.exs) ([05a093a](https://github.com/WTTJ/chargebeex/commit/05a093a57677ec754ac8508933dcf3d8b6629790))
* **deps:** lock file maintenance [mix] (mix.exs) ([27f121b](https://github.com/WTTJ/chargebeex/commit/27f121b76ffa588f901fb0c3f1254048abcecdba))
* **deps:** update commitizen/commitizen docker tag to v4.18.0 ([d4e6ed7](https://github.com/WTTJ/chargebeex/commit/d4e6ed706f1fcd5d94b559c72e6e6d54f1026055))
* **deps:** update commitizen/commitizen docker tag to v4.18.0 ([9d7aad3](https://github.com/WTTJ/chargebeex/commit/9d7aad342f1530d3c2a4d70ab93d1cc3b2f796fd))
* **deps:** update elixir patch updates ([e100b42](https://github.com/WTTJ/chargebeex/commit/e100b427c186a27040d436d9a5fe59756b067e50))
* **deps:** update elixir patch updates ([01611c3](https://github.com/WTTJ/chargebeex/commit/01611c319652e4ad11bd8760ffba4a89af9645a8))

## [0.9.1](https://github.com/WTTJ/chargebeex/compare/v0.9.0...0.9.1) (2026-08-17)


### Bug Fixes

* drop Elixir 1.14.x from CI matrix, require ~&gt; 1.15 ([#232](https://github.com/WTTJ/chargebeex/issues/232)) ([5e0b6ef](https://github.com/WTTJ/chargebeex/commit/5e0b6efbb69637ed309c2c031e9c8baba8988ac7))
* inline release-please action instead of calling private reusable workflow ([#233](https://github.com/WTTJ/chargebeex/issues/233)) ([c3c9816](https://github.com/WTTJ/chargebeex/commit/c3c9816ee4f8a64599d941aea13a3c544cb97f8a))


### Chores

* **deps:** lock file maintenance [mix] (mix.exs) ([#212](https://github.com/WTTJ/chargebeex/issues/212)) ([329d754](https://github.com/WTTJ/chargebeex/commit/329d754c92dfae610931d38f3aa5d62c0e88ffc5))
* **deps:** update [mix] hammox (~&gt; 0.5 → ~&gt; 1.0) ([#230](https://github.com/WTTJ/chargebeex/issues/230)) ([e4b1745](https://github.com/WTTJ/chargebeex/commit/e4b1745684d8054c37c45bbbcde75cc662010953))
* **deps:** update [mix] plug (1.19.2 → 1.19.5) [security] ([#224](https://github.com/WTTJ/chargebeex/issues/224)) ([f09a03f](https://github.com/WTTJ/chargebeex/commit/f09a03fecbc11ef839146920d1b22b10add5446a))
* **deps:** update actions/cache action (v4 → v6) ([#226](https://github.com/WTTJ/chargebeex/issues/226)) ([7d86bb3](https://github.com/WTTJ/chargebeex/commit/7d86bb3f3f1b6034122d6269ce8ef2febc06d847))
* **deps:** update actions/checkout action (v4 → v7) ([#221](https://github.com/WTTJ/chargebeex/issues/221)) ([13c266b](https://github.com/WTTJ/chargebeex/commit/13c266bc78c934ae55d1aa5e59e01d59c87a1251))
* **deps:** update elixir patch updates ([#227](https://github.com/WTTJ/chargebeex/issues/227)) ([f897c9a](https://github.com/WTTJ/chargebeex/commit/f897c9a6db16f570fa85c887ee818dac97bcf186))
* migrate to release-please and commit-check workflows ([#223](https://github.com/WTTJ/chargebeex/issues/223)) ([40b99bd](https://github.com/WTTJ/chargebeex/commit/40b99bd615904ce603b47e6c3888b4008539d913))
