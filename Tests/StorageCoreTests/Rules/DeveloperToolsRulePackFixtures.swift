@testable import StorageCore

enum DeveloperToolsRulePackFixtures {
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
            application: "Visual Studio Code",
            path: "~/Library/Application Support/Code/Cache/index",
            ruleID: "vscode-cache",
            recommendation: .safeToClean
        ),
        ApplicationFixture(
            application: "Cursor",
            path: "~/Library/Application Support/Cursor/GPUCache/data_0",
            ruleID: "cursor-cache",
            recommendation: .safeToClean
        ),
        ApplicationFixture(
            application: "Windsurf",
            path: "~/Library/Application Support/Windsurf/logs/session/main.log",
            ruleID: "windsurf-logs",
            recommendation: .safeToClean
        ),
        ApplicationFixture(
            application: "Android Studio",
            path: "~/Library/Android/sdk/system-images/android-36/system.img",
            ruleID: "android-sdk-artifacts",
            recommendation: .review
        ),
        ApplicationFixture(
            application: "IntelliJ IDEA",
            path: "~/Library/Caches/JetBrains/IntelliJIdea2026.2/index/item",
            ruleID: "jetbrains-system-data",
            recommendation: .review
        ),
        ApplicationFixture(
            application: "PyCharm",
            path: "~/Library/Caches/JetBrains/PyCharm2026.2/index/item",
            ruleID: "jetbrains-system-data",
            recommendation: .review
        ),
        ApplicationFixture(
            application: "WebStorm",
            path: "~/Library/Caches/JetBrains/WebStorm2026.2/index/item",
            ruleID: "jetbrains-system-data",
            recommendation: .review
        ),
        ApplicationFixture(
            application: "CLion",
            path: "~/Library/Caches/JetBrains/CLion2026.2/index/item",
            ruleID: "jetbrains-system-data",
            recommendation: .review
        ),
        ApplicationFixture(
            application: "GoLand",
            path: "~/Library/Caches/JetBrains/GoLand2026.2/index/item",
            ruleID: "jetbrains-system-data",
            recommendation: .review
        ),
        ApplicationFixture(
            application: "PhpStorm",
            path: "~/Library/Caches/JetBrains/PhpStorm2026.2/index/item",
            ruleID: "jetbrains-system-data",
            recommendation: .review
        ),
        ApplicationFixture(
            application: "Rider",
            path: "~/Library/Caches/JetBrains/Rider2026.2/index/item",
            ruleID: "jetbrains-system-data",
            recommendation: .review
        ),
        ApplicationFixture(
            application: "RubyMine",
            path: "~/Library/Caches/JetBrains/RubyMine2026.2/index/item",
            ruleID: "jetbrains-system-data",
            recommendation: .review
        ),
        ApplicationFixture(
            application: "DataGrip",
            path: "~/Library/Caches/JetBrains/DataGrip2026.2/index/item",
            ruleID: "jetbrains-system-data",
            recommendation: .review
        ),
        ApplicationFixture(
            application: "Fleet",
            path: "~/Library/Caches/JetBrains/Fleet/index/item",
            ruleID: "jetbrains-system-data",
            recommendation: .review
        ),
        ApplicationFixture(
            application: "Eclipse",
            path: "~/.eclipse/org.eclipse.platform/configuration",
            ruleID: "eclipse-user-data",
            recommendation: .keep
        ),
    ]

    static let classificationFixtures = [
        ClassificationFixture(
            path: "~/Library/Application Support/Code/Code Cache/js/index",
            ruleID: "vscode-cache",
            riskLevel: .safe,
            safeToDelete: true,
            recommendation: .safeToClean
        ),
        ClassificationFixture(
            path: "~/Library/Application Support/Cursor/CachedExtensionVSIXs/tool.vsix",
            ruleID: "cursor-extension-download-cache",
            riskLevel: .review,
            safeToDelete: false,
            recommendation: .review
        ),
        ClassificationFixture(
            path: "~/.android/avd/Pixel.avd/userdata-qemu.img",
            ruleID: "android-avd-artifacts",
            riskLevel: .review,
            safeToDelete: false,
            recommendation: .review
        ),
        ClassificationFixture(
            path: "~/.gradle/caches/modules-2/files-2.1/dependency.jar",
            ruleID: "gradle-caches",
            riskLevel: .safe,
            safeToDelete: true,
            recommendation: .safeToClean
        ),
        ClassificationFixture(
            path: "~/Library/Application Support/JetBrains/Rider2026.2/plugins/plugin.jar",
            ruleID: "jetbrains-configuration",
            riskLevel: .critical,
            safeToDelete: false,
            recommendation: .keep
        ),
    ]

    static let precedenceFixtures = [
        PrecedenceFixture(
            path: "~/Library/Application Support/Code/Cache/index",
            winningRuleID: "vscode-cache",
            discardedRuleID: "vscode-user-data"
        ),
        PrecedenceFixture(
            path: "~/Library/Application Support/Cursor/CachedExtensions/tool.vsix",
            winningRuleID: "cursor-extension-download-cache",
            discardedRuleID: "cursor-user-data"
        ),
        PrecedenceFixture(
            path: "~/Library/Application Support/Windsurf/logs/main.log",
            winningRuleID: "windsurf-logs",
            discardedRuleID: "windsurf-user-data"
        ),
        PrecedenceFixture(
            path: "~/.gradle/caches/modules-2/component.bin",
            winningRuleID: "gradle-caches",
            discardedRuleID: "gradle-user-configuration"
        ),
        PrecedenceFixture(
            path: "~/.android/avd/Pixel.avd/config.ini",
            winningRuleID: "android-avd-artifacts",
            discardedRuleID: "android-user-configuration"
        ),
    ]

    static let protectedPaths = [
        "~/Library/Application Support/Code/User/settings.json",
        "~/Library/Application Support/Code/User/keybindings.json",
        "~/Library/Application Support/Code/User/snippets/swift.json",
        "~/Library/Application Support/Code/User/profiles/profile/settings.json",
        "~/.vscode/extensions/ms-swift.swift/extension.js",
        "~/Library/Application Support/Cursor/User/settings.json",
        "~/.cursor/extensions/example/extension.js",
        "~/Library/Application Support/Windsurf/User/settings.json",
        "~/.windsurf/extensions/example/extension.js",
        "~/.codeium/windsurf/hooks.json",
        "~/Library/Application Support/JetBrains/IntelliJIdea2026.2/options/ide.xml",
        "~/Library/Application Support/JetBrains/PyCharm2026.2/plugins/plugin.jar",
        "~/.android/repositories.cfg",
        "~/.gradle/gradle.properties",
        "~/.p2/pool/plugins/org.eclipse.core.runtime.jar",
    ]

    static let unknownProjectPaths = [
        "~/Projects/Owly/.vscode/settings.json",
        "~/Projects/Example/.idea/workspace.xml",
        "~/AndroidStudioProjects/App/src/main/MainActivity.kt",
        "~/eclipse-workspace/Project/.metadata/.log",
        "~/Code/App/.windsurf/workflows/release.md",
        "~/Code/App/Sources/main.swift",
    ]
}
