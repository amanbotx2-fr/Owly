import Foundation

/// Strongly typed failures produced by the filesystem scanner.
public enum ScannerError: Error, Equatable, Sendable {
    /// A scanner option cannot be used.
    case invalidConfiguration(reason: String)

    /// The scan root is not a file URL.
    case unsupportedURL(String)

    /// The requested filesystem item does not exist.
    case itemNotFound(path: String)

    /// The requested path is excluded by the scanner configuration.
    case excludedRoot(path: String)

    /// The scanner does not have permission to read a filesystem item.
    case permissionDenied(path: String)

    /// The scanner does not have permission and retained the native failure context.
    case permissionDeniedWithDiagnostics(
        path: String,
        diagnostic: ScannerDiagnostic
    )

    /// A symbolic link has no reachable destination.
    case brokenSymbolicLink(path: String)

    /// Metadata could not be read for a filesystem item.
    case metadataReadFailed(path: String, reason: String)

    /// A directory could not be enumerated.
    case directoryEnumerationFailed(path: String, reason: String)

    /// A filesystem total exceeded the numeric range supported by the model.
    case arithmeticOverflow(path: String)

    /// The scan was cancelled by its caller or enclosing task.
    case cancelled
}

extension ScannerError: LocalizedError {
    /// A human-readable description of the scanner failure.
    public var errorDescription: String? {
        switch self {
        case .invalidConfiguration(let reason):
            "Invalid scanner configuration: \(reason)"
        case .unsupportedURL(let value):
            "The scan root is not a file URL: \(value)"
        case .itemNotFound(let path):
            "The filesystem item does not exist: \(path)"
        case .excludedRoot(let path):
            "The scan root is excluded: \(path)"
        case .permissionDenied(let path),
            .permissionDeniedWithDiagnostics(let path, _):
            "Permission was denied while reading: \(path)"
        case .brokenSymbolicLink(let path):
            "The symbolic link has no reachable destination: \(path)"
        case .metadataReadFailed(let path, let reason):
            "Could not read metadata for \(path): \(reason)"
        case .directoryEnumerationFailed(let path, let reason):
            "Could not enumerate \(path): \(reason)"
        case .arithmeticOverflow(let path):
            "Filesystem totals exceeded the supported range at: \(path)"
        case .cancelled:
            "The filesystem scan was cancelled."
        }
    }
}

extension ScannerError {
    static func metadataFailure(
        for path: String,
        api: ScannerFileSystemAPI = .attributesOfItem,
        error: any Error
    ) -> ScannerError {
        mappedFilesystemFailure(
            for: path,
            api: api,
            error: error,
            fallback: { .metadataReadFailed(path: path, reason: $0) }
        )
    }

    static func enumerationFailure(for path: String, error: any Error) -> ScannerError {
        mappedFilesystemFailure(
            for: path,
            api: .contentsOfDirectory,
            error: error,
            fallback: { .directoryEnumerationFailed(path: path, reason: $0) }
        )
    }

    private static func mappedFilesystemFailure(
        for path: String,
        api: ScannerFileSystemAPI,
        error: any Error,
        fallback: (String) -> ScannerError
    ) -> ScannerError {
        if let scannerError = error as? ScannerError {
            return scannerError
        }

        let errorChain = underlyingErrors(startingWith: error as NSError)

        if errorChain.contains(where: isPermissionError) {
            return .permissionDeniedWithDiagnostics(
                path: path,
                diagnostic: permissionDiagnostic(
                    path: path,
                    api: api,
                    errors: errorChain
                )
            )
        }

        if errorChain.contains(where: isMissingItemError) {
            return .itemNotFound(path: path)
        }

        return fallback((error as NSError).localizedDescription)
    }

    private static func underlyingErrors(startingWith error: NSError) -> [NSError] {
        var errors = [error]
        var current = error

        while let underlying = current.userInfo[NSUnderlyingErrorKey] as? NSError {
            guard !errors.contains(where: { $0 === underlying }) else {
                break
            }
            errors.append(underlying)
            current = underlying
        }

        return errors
    }

    private static func isPermissionError(_ error: NSError) -> Bool {
        if error.domain == NSCocoaErrorDomain {
            return error.code == CocoaError.Code.fileReadNoPermission.rawValue
                || error.code == CocoaError.Code.fileWriteNoPermission.rawValue
        }

        if error.domain == NSPOSIXErrorDomain {
            return error.code == Int(POSIXErrorCode.EACCES.rawValue)
                || error.code == Int(POSIXErrorCode.EPERM.rawValue)
        }

        return false
    }

    private static func isMissingItemError(_ error: NSError) -> Bool {
        if error.domain == NSCocoaErrorDomain {
            return error.code == CocoaError.Code.fileNoSuchFile.rawValue
                || error.code == CocoaError.Code.fileReadNoSuchFile.rawValue
        }

        return error.domain == NSPOSIXErrorDomain
            && error.code == Int(POSIXErrorCode.ENOENT.rawValue)
    }

    private static func permissionDiagnostic(
        path: String,
        api: ScannerFileSystemAPI,
        errors: [NSError]
    ) -> ScannerDiagnostic {
        let cocoaErrorCode = errors.first {
            $0.domain == NSCocoaErrorDomain
        }?.code
        let posixErrorCode = errors.first {
            $0.domain == NSPOSIXErrorDomain
        }?.code

        return ScannerDiagnostic(
            path: path,
            api: api,
            reason: permissionReason(posixErrorCode: posixErrorCode),
            cocoaErrorCode: cocoaErrorCode,
            posixErrorCode: posixErrorCode
        )
    }

    private static func permissionReason(posixErrorCode: Int?) -> String {
        switch posixErrorCode {
        case Int(POSIXErrorCode.EPERM.rawValue):
            "Operation not permitted"
        case Int(POSIXErrorCode.EACCES.rawValue):
            "Permission denied"
        default:
            "Permission denied"
        }
    }
}
