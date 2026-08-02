import Foundation
import XCTest

@testable import StorageCLI

final class ConfigurationBenchmarks: XCTestCase {
    func testCompleteConfigurationStartupResolution() {
        let source = """
            theme: dark
            report:
              default: html
              html:
                theme: auto
                open: false
            output:
              color: auto
              progress: true
              unicode: true
              timestamps: false
            logging:
              level: warning
            analytics:
              enabled: true
              applicationLimit: 10
            explain:
              verbose: false
            packs:
              enabled: true
            customRules:
              enabled: true
            validation:
              strict: true
            """
        let reader = ConfigurationBenchmarkReader(data: Data(source.utf8))
        let result = BenchmarkHarness.measure(
            target: .configurationLoading,
            datasetSize: ConfigurationDefaults.keyOrder.count
        ) {
            let state = ConfigurationLoader(reader: reader).load(
                from: URL(fileURLWithPath: "/benchmark/config.yaml"),
                environment: ["OWLY_LOG_LEVEL": "debug"]
            )
            return UInt64(
                state.document.values.count
                    + state.diagnostics.count
                    + state.configuration.analytics.applicationLimit
            )
        }

        BenchmarkHarness.assertValid(
            result,
            expectedDatasetSize: ConfigurationDefaults.keyOrder.count
        )
    }
}

private struct ConfigurationBenchmarkReader: ConfigurationFileReader {
    let data: Data

    func read(at _: URL) -> ConfigurationFileReadResult {
        .contents(data)
    }
}
