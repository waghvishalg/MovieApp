import Foundation

enum RemoteResponseMappingError: LocalizedError {
    case missingResponseConfig
    case invalidRoot(String)
    case invalidCollection
    case invalidObject

    var errorDescription: String? {
        switch self {
        case .missingResponseConfig:
            return "The screen JSON is missing a response configuration."
        case .invalidRoot(let root):
            return "The response root '\(root)' could not be resolved."
        case .invalidCollection:
            return "The response payload is not a collection."
        case .invalidObject:
            return "The response payload is not an object."
        }
    }
}

struct RemoteResponseMapper {
    func extractCollection(
        from payload: [String: Any],
        using response: ResponseConfig
    ) throws -> [[String: Any]] {
        guard response.type == .collection else {
            throw RemoteResponseMappingError.invalidCollection
        }

        let rootValue = try rootValue(from: payload, root: response.root)
        guard let collection = rootValue as? [[String: Any]] else {
            throw RemoteResponseMappingError.invalidCollection
        }

        return collection
    }

    func extractObject(
        from payload: [String: Any],
        using response: ResponseConfig
    ) throws -> [String: Any] {
        guard response.type == .object else {
            throw RemoteResponseMappingError.invalidObject
        }

        let rootValue = try rootValue(from: payload, root: response.root)
        guard let object = rootValue as? [String: Any] else {
            throw RemoteResponseMappingError.invalidObject
        }

        return object
    }

    func mapObject(
        _ object: [String: Any],
        using fieldMapping: FieldMapping
    ) -> [String: String] {
        guard fieldMapping.values.isEmpty == false else {
            return object.reduce(into: [String: String]()) { result, entry in
                if let value = scalarString(from: entry.value) {
                    result[entry.key] = value
                }
            }
        }

        return fieldMapping.values.reduce(into: [String: String]()) { result, entry in
            if let value = scalarString(from: value(at: entry.value, in: object)) {
                result[entry.key] = value
            }
        }
    }

    func placeholderParameters(
        rawObject: [String: Any],
        mappedObject: [String: String]
    ) -> [String: String] {
        var parameters = rawObject.reduce(into: [String: String]()) { result, entry in
            if let value = scalarString(from: entry.value) {
                result[entry.key] = value
            }
        }

        for (key, value) in mappedObject {
            parameters[key] = value
        }

        if let id = mappedObject["id"] ?? mappedObject["imdbID"] {
            parameters["seriesId"] = id
            parameters["id"] = id
            parameters["imdbID"] = id
        }

        return parameters
    }

    private func rootValue(from payload: [String: Any], root: String?) throws -> Any {
        guard let root, root.isEmpty == false else {
            return payload
        }

        guard let value = value(at: root, in: payload) else {
            throw RemoteResponseMappingError.invalidRoot(root)
        }

        return value
    }

    private func value(at path: String, in object: [String: Any]) -> Any? {
        let segments = path.split(separator: ".").map(String.init)
        guard segments.isEmpty == false else {
            return nil
        }

        var current: Any = object
        for segment in segments {
            if let dictionary = current as? [String: Any] {
                guard let next = dictionary[segment] else {
                    return nil
                }
                current = next
            } else if let array = current as? [Any], let index = Int(segment), array.indices.contains(index) {
                current = array[index]
            } else {
                return nil
            }
        }

        return current
    }

    private func scalarString(from value: Any?) -> String? {
        switch value {
        case nil, is NSNull:
            return nil
        case let string as String:
            return string
        case let int as Int:
            return String(int)
        case let double as Double:
            return String(double)
        case let bool as Bool:
            return bool ? "true" : "false"
        case let number as NSNumber:
            return number.stringValue
        default:
            return nil
        }
    }
}
