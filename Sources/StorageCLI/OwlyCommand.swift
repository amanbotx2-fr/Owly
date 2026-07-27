import ArgumentParser
import StorageCore

@main
struct OwlyCommand: ParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "owly",
        abstract: "\(OwlyCore.productName) is a macOS storage intelligence CLI."
    )

    mutating func run() {}
}
