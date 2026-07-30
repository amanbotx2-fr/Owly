@testable import StorageCore

enum PackageManagersRulePackFixtures {
    struct ApplicationFixture {
        let application: String
        let path: String
        let ruleID: String
        let recommendation: IntelligenceRecommendation.Kind
    }

    struct ClassificationFixture {
        let path: String
        let ruleID: String
        let riskLevel: RiskLevel
        let safeToDelete: Bool
        let recommendation: IntelligenceRecommendation.Kind
    }

    struct PrecedenceFixture {
        let path: String
        let winningRuleID: String
        let discardedRuleID: String
    }

    static let applicationFixtures = [
        ApplicationFixture(
            application: "Homebrew",
            path: "~/Library/Caches/Homebrew/downloads/package.tar.gz",
            ruleID: "homebrew-download-cache",
            recommendation: .safeToClean
        ),
        ApplicationFixture(
            application: "npm",
            path: "~/.npm/_cacache/content-v2/package",
            ruleID: "npm-cache",
            recommendation: .safeToClean
        ),
        ApplicationFixture(
            application: "pnpm",
            path: "~/Library/pnpm/store/v10/files/content",
            ruleID: "pnpm-content-addressable-store",
            recommendation: .safeToClean
        ),
        ApplicationFixture(
            application: "Yarn",
            path: "~/.yarn/berry/cache/lodash.zip",
            ruleID: "yarn-global-cache",
            recommendation: .safeToClean
        ),
        ApplicationFixture(
            application: "Bun",
            path: "~/.bun/install/cache/lodash/package.json",
            ruleID: "bun-install-cache",
            recommendation: .safeToClean
        ),
        ApplicationFixture(
            application: "pip",
            path: "~/Library/Caches/pip/wheels/package.whl",
            ruleID: "pip-cache",
            recommendation: .safeToClean
        ),
        ApplicationFixture(
            application: "uv",
            path: "~/.cache/uv/wheels-v5/package.whl",
            ruleID: "uv-cache",
            recommendation: .safeToClean
        ),
        ApplicationFixture(
            application: "Poetry",
            path: "~/Library/Caches/pypoetry/artifacts/package.whl",
            ruleID: "poetry-cache",
            recommendation: .safeToClean
        ),
        ApplicationFixture(
            application: "Conda",
            path: "~/miniforge3/pkgs/python-3.13/package.tar.bz2",
            ruleID: "conda-package-caches",
            recommendation: .review
        ),
        ApplicationFixture(
            application: "Cargo",
            path: "~/.cargo/registry/cache/index.crates.io/crate.crate",
            ruleID: "cargo-registry-cache",
            recommendation: .safeToClean
        ),
        ApplicationFixture(
            application: "Maven",
            path: "~/.m2/repository/org/example/library.jar",
            ruleID: "maven-local-repository",
            recommendation: .review
        ),
        ApplicationFixture(
            application: "Gradle",
            path: "~/.gradle/caches/modules-2/files-2.1/library.jar",
            ruleID: "gradle-caches",
            recommendation: .safeToClean
        ),
    ]

    static let classificationFixtures = [
        ClassificationFixture(
            path: "~/Library/Logs/Homebrew/package/01.build.log",
            ruleID: "homebrew-build-logs",
            riskLevel: .safe,
            safeToDelete: true,
            recommendation: .safeToClean
        ),
        ClassificationFixture(
            path: "~/Library/Caches/pnpm/metadata-v1/registry.json",
            ruleID: "pnpm-cache",
            riskLevel: .safe,
            safeToDelete: true,
            recommendation: .safeToClean
        ),
        ClassificationFixture(
            path: "~/.cargo/registry/index/index.crates.io/config.json",
            ruleID: "cargo-registry-index",
            riskLevel: .review,
            safeToDelete: false,
            recommendation: .review
        ),
        ClassificationFixture(
            path: "/opt/miniconda3/pkgs/openssl/info/index.json",
            ruleID: "conda-package-caches",
            riskLevel: .review,
            safeToDelete: false,
            recommendation: .review
        ),
        ClassificationFixture(
            path: "~/.m2/repository/com/example/private/1.0/private.jar",
            ruleID: "maven-local-repository",
            riskLevel: .review,
            safeToDelete: false,
            recommendation: .review
        ),
        ClassificationFixture(
            path: "/opt/homebrew/Cellar/swiftlint/0.60/bin/swiftlint",
            ruleID: "homebrew-installed-packages",
            riskLevel: .critical,
            safeToDelete: false,
            recommendation: .keep
        ),
        ClassificationFixture(
            path: "~/Library/Caches/pypoetry/virtualenvs/app/bin/python",
            ruleID: "poetry-virtual-environments",
            riskLevel: .critical,
            safeToDelete: false,
            recommendation: .keep
        ),
        ClassificationFixture(
            path: "~/.local/share/uv/python/cpython-3.13/bin/python",
            ruleID: "uv-managed-data",
            riskLevel: .critical,
            safeToDelete: false,
            recommendation: .keep
        ),
    ]

    static let precedenceFixtures = [
        PrecedenceFixture(
            path: "~/.bun/install/cache/react/package.json",
            winningRuleID: "bun-install-cache",
            discardedRuleID: "bun-user-data"
        ),
        PrecedenceFixture(
            path: "~/.cargo/registry/cache/index.crates.io/crate.crate",
            winningRuleID: "cargo-registry-cache",
            discardedRuleID: "cargo-user-data"
        ),
        PrecedenceFixture(
            path: "~/miniconda3/pkgs/python/info/index.json",
            winningRuleID: "conda-package-caches",
            discardedRuleID: "conda-user-data"
        ),
        PrecedenceFixture(
            path: "~/.m2/repository/org/example/library.jar",
            winningRuleID: "maven-local-repository",
            discardedRuleID: "maven-user-configuration"
        ),
        PrecedenceFixture(
            path: "~/Library/Caches/pypoetry/virtualenvs/app/bin/python",
            winningRuleID: "poetry-virtual-environments",
            discardedRuleID: "poetry-cache"
        ),
        PrecedenceFixture(
            path: "~/.yarn/berry/cache/react.zip",
            winningRuleID: "yarn-global-cache",
            discardedRuleID: "yarn-user-data"
        ),
        PrecedenceFixture(
            path: "~/.gradle/caches/modules-2/component.bin",
            winningRuleID: "gradle-caches",
            discardedRuleID: "gradle-user-configuration"
        ),
    ]

    static let protectedPaths = [
        "~/.Brewfile",
        "/usr/local/Caskroom/firefox/latest/Firefox.app",
        "/usr/local/lib/node_modules/typescript/bin/tsc",
        "~/.npmrc",
        "~/Library/pnpm/global/5/node_modules/typescript/package.json",
        "~/.config/pnpm/config.yaml",
        "~/.yarnrc.yml",
        "~/.bunfig.toml",
        "~/Library/Application Support/pip/pip.conf",
        "~/.config/uv/uv.toml",
        "~/Library/Application Support/pypoetry/auth.toml",
        "~/Library/Caches/pypoetry/virtualenvs/project/bin/python",
        "~/miniforge3/envs/development/bin/python",
        "~/.condarc",
        "~/.cargo/credentials.toml",
        "~/.m2/settings-security.xml",
        "~/.gradle/gradle.properties",
    ]

    static let unknownProjectPaths = [
        "~/Projects/WebApp/node_modules/react/index.js",
        "~/Projects/PythonApp/vendor/package.py",
        "~/Projects/iOSApp/Pods/Framework/Framework",
        "~/Projects/SwiftApp/.build/debug/SwiftApp",
        "~/Projects/RustApp/target/release/rust-app",
        "~/Projects/WebApp/dist/index.js",
        "~/Projects/JavaApp/build/classes/Main.class",
        "~/Projects/WebApp/.yarn/cache/react.zip",
        "~/Projects/PythonApp/.venv/bin/python",
        "~/Projects/RustApp/.cargo/config.toml",
    ]
}
