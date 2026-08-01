/// Visual theme embedded into a standalone HTML report.
enum HTMLTheme: String, CaseIterable, Equatable, Hashable, Sendable {
    /// Follow the viewer's operating-system preference.
    case auto

    /// Always use the light report palette.
    case light

    /// Always use the dark report palette.
    case dark
}
