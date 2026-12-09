import Foundation

@MainActor
final class CaptureService {

    private var process: Process?

    func capture(to url: URL) async throws -> Bool {

        guard process == nil else {
            return false
        }

        let task = Process()

        task.executableURL = URL(
            fileURLWithPath: "/usr/sbin/screencapture"
        )

        task.arguments = [
            "-i",
            "-x",
            "-t", "png",
            url.path
        ]

        process = task

        defer {
            process = nil
        }

        let status: Int32 =
            try await withCheckedThrowingContinuation {
                continuation in

                task.terminationHandler = { result in
                    continuation.resume(
                        returning: result.terminationStatus
                    )
                }

                do {
                    try task.run()
                } catch {
                    task.terminationHandler = nil
                    continuation.resume(throwing: error)
                }
            }

        return status == 0 &&
            FileManager.default.fileExists(atPath: url.path)
    }

    func cancel() {
        if let process, process.isRunning {
            process.terminate()
        }
    }
}
