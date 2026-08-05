# Developer Ecosystem Expansion

Milestone 2 extends Owly's bundled knowledge base with deterministic storage rules for additional
language, dependency, and game-development ecosystems. It adds data only: scanner behavior,
matching, precedence, intelligence, command semantics, exit codes, and versioned output schemas
remain unchanged.

## Coverage

The milestone adds 23 schema-version-two rules and 36 unique path patterns:

| Ecosystem | Rules | Recognized storage |
| --- | ---: | --- |
| Flutter and Dart | 3 | Pub package cache, mixed Pub shared data, and user configuration |
| Go | 4 | Build cache, module cache, installed tools, GOPATH source, and user configuration |
| Ruby, Bundler, and RubyGems | 4 | Bundler cache and configuration, installed Ruby toolchains, gems, and credentials |
| CocoaPods | 3 | Download cache, specification repositories, and user configuration |
| Carthage | 1 | Shared dependency cache |
| Unity | 4 | Package cache, diagnostic logs, Asset Store downloads, configuration, and licensing |
| Unreal Engine | 2 | Derived Data Cache and protected user configuration |
| Godot | 2 | Editor cache, settings, export templates, and project user data |
| **Total** | **23** | **36 exact or directory-prefix patterns** |

Cargo already had complete coverage for its stable global registry cache, registry index,
configuration, credentials, and installed tools. Milestone 2 deliberately does not duplicate
those rules or guess project-local `target` directories.

## Safety policy

### Safe to clean

Only homogeneous, regenerable, globally namespaced storage is safe:

- Dart Pub's hosted, Git, and temporary package-cache children;
- Go's build and module caches;
- Bundler's user cache;
- CocoaPods and Carthage download caches;
- Unity Package Manager cache and diagnostic logs;
- Unreal Engine's documented disposable Derived Data Cache; and
- Godot's macOS editor cache.

Removing safe data may cause a later download, rebuild, shader compilation, or index refresh. The
rule explanation and cleanup strategy state that impact explicitly.

### Review

Owly requires review when data is usually recoverable but may affect offline or configured
workflows:

- Pub shared data outside known download-cache children can include globally activated tools;
- CocoaPods repositories can include private specification sources; and
- Unity Asset Store downloads may no longer be readily available or may be costly to retrieve.

Review data never enters automatic cleanup planning.

### Keep

Owly protects:

- Flutter, Dart, Go, Bundler, CocoaPods, Unity, Unreal Engine, and Godot configuration;
- RubyGems credentials and user-installed gems;
- rbenv and RVM toolchains;
- installed Go tools and source under conventional GOPATH locations;
- Unity licensing state; and
- Godot export templates and application data produced by projects.

Broad protected roots are fallbacks. A narrower safe or review rule wins only through the frozen
component-depth and path-length precedence policy.

## Intentionally unknown paths

Owly does not infer ownership from a directory name. The following remain unknown unless another
existing rule independently recognizes them:

- user-selected Flutter SDK installations;
- project `.dart_tool`, `.bundle`, `vendor/bundle`, `Pods`, `Carthage`, `.godot`, and build
  directories;
- arbitrary Go modules and GOPATH values outside the documented default;
- Unity `Assets`, `ProjectSettings`, and other project content;
- Unreal Engine project `Content`, `Config`, `Source`, `Saved`, and custom DDC roots; and
- any user-selected game-engine project, asset, plugin, or export location.

Unknown is a deliberate safety outcome and cannot become a cleanup candidate.

## Deterministic precedence examples

The rules reuse existing resolution without priority-based behavior:

```text
~/.bundle/                         Keep
└── cache/                         Safe to Clean

~/.cocoapods/                     Keep
└── repos/                         Review

~/Library/Unity/                  Keep
├── cache/                         Safe to Clean
└── Asset Store-5.x/               Review

~/Library/Application Support/Epic/UnrealEngine/   Keep
└── Common/DerivedDataCache/                        Safe to Clean
```

Component boundaries are mandatory. For example, `cache-backup` does not match a `cache/`
pattern and falls back to the broader protected rule when one exists.

## Fixture validation

All 23 rules are covered by 58 declaration-ordered fixtures in
[`Tests/Fixtures/RuleFixtures/developer-ecosystems`](../../Tests/Fixtures/RuleFixtures/developer-ecosystems).
The suite checks positive matches, component boundaries, protected project paths, unknown paths,
precedence, recommendations, risk, confidence, built-in provenance, and explanation metadata.

Run the exact production pipeline without scanning:

```bash
swift run owly validate-rules \
  Tests/Fixtures/RuleFixtures/developer-ecosystems \
  --run-tests

swift run owly validate-rules \
  Tests/Fixtures/RuleFixtures/developer-ecosystems \
  --run-tests \
  --json
```

The fixture target contains no Custom Rules. The production fixture registry loader therefore
compiles the bundled registry once and executes every synthetic candidate through production
matching, conflict resolution, recommendation, and explainability components.

## Authoring and review

New work in these ecosystems must follow the [Rule Authoring Guide](../RULE_AUTHORING.md), the
[Rule Schema](../RULE_SCHEMA.md), and the [Rule Fixture Harness](RULE_FIXTURES.md). Add a rule only
when a vendor document or maintained upstream source establishes a stable macOS location. Prefer
unknown over a broad or project-name-based pattern.

The authoritative path references live in each bundled JSON rule so reviewers can evaluate the
claim beside its metadata.
