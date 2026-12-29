//
// Swiftfin is subject to the terms of the Mozilla Public
// License, v2.0. If a copy of the MPL was not distributed with this
// file, you can obtain one at https://mozilla.org/MPL/2.0/.
//
// Copyright (c) 2026 Jellyfin & Jellyfin Contributors
//

import CoreData
import Foundation
import Pulse
import UIKit

@MainActor
extension LoggerStore {

    func exportText() async throws -> String {
        let header = """
        ---
        client: Swiftfin \(UIDevice.platform)
        client_version: \(UIApplication.appVersion ?? .emptyDash) (\(UIApplication.bundleVersion ?? .emptyDash))
        client_repository: https://github.com/jellyfin/Swiftfin
        system_version: \(UIDevice.current.systemVersion)
        type: log_report
        format: markdown
        ---
        """

        let context = newBackgroundContext()

        let logs = try await context.perform {
            let request = NSFetchRequest<LoggerMessageEntity>(entityName: "LoggerMessageEntity")
            request.sortDescriptors = [NSSortDescriptor(keyPath: \LoggerMessageEntity.createdAt, ascending: false)]
            request.relationshipKeyPathsForPrefetching = ["task"]
            request.fetchLimit = 10000

            // The server rejects documents over 1 MB
            var remainingSize = 950_000

            return try context.fetch(request)
                .map(\.exportText)
                .prefix { line in
                    remainingSize -= line.utf8.count + 1
                    return remainingSize > 0
                }
                .reversed()
                .joined(separator: "\n")
        }

        return "\(header)\n\n```log\n\(logs)\n```\n"
    }
}

extension LoggerMessageEntity {

    var exportText: String {
        let level = LoggerStore.Level(rawValue: self.level)?.name ?? .emptyDash
        let content: String = if let task {
            // Intentionally leave out the host for entries that may belong to another server
            [
                task.httpMethod,
                task.path,
                task.parsedURLComponents?.query,
                task.statusCode.description,
                task.errorDebugDescription,
            ]
                .compactMap(\.self)
                .joined(separator: " ")
        } else {
            "\(file)#\(line):\(function) \(text) \(rawMetadata)"
        }

        return "\(createdAt.formatted(.iso8601)) [\(level)] \(content)"
            .replacingOccurrences(
                of: #"(?i)\b(api_?key|access_?token|token|secret|password|pw)("?\s*[=:]\s*"?)[^&\s,"]+"#,
                with: "$1$2<redacted>",
                options: .regularExpression
            )
            .replacingOccurrences(
                of: #"(?i)(/Auth/Keys/)[^/?\s]+"#,
                with: "$1<redacted>",
                options: .regularExpression
            )
    }
}
