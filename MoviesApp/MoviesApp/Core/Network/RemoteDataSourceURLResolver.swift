import Foundation

protocol RemoteDataSourceURLResolving {
    func resolve(template: String, parameters: [String: String]) -> String
    func resolve(values: [String: String], parameters: [String: String]) -> [String: String]
}

struct RemoteDataSourceURLResolver: RemoteDataSourceURLResolving {
    func resolve(template: String, parameters: [String: String]) -> String {
        let pattern = #"\{\{([a-zA-Z0-9_.]+)\}\}"#
        guard let regex = try? NSRegularExpression(pattern: pattern) else {
            return template
        }

        var resolved = template
        let matches = regex.matches(
            in: template,
            range: NSRange(template.startIndex..<template.endIndex, in: template)
        ).reversed()

        for match in matches {
            guard let fullRange = Range(match.range(at: 0), in: resolved),
                  let keyRange = Range(match.range(at: 1), in: resolved) else {
                continue
            }

            let key = String(resolved[keyRange])
            let replacement = parameters[key] ?? ""
            resolved.replaceSubrange(fullRange, with: replacement)
        }

        return resolved
    }

    func resolve(values: [String: String], parameters: [String: String]) -> [String: String] {
        values.reduce(into: [String: String]()) { result, entry in
            result[resolve(template: entry.key, parameters: parameters)] = resolve(
                template: entry.value,
                parameters: parameters
            )
        }
    }
}
