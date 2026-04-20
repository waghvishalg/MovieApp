import Foundation

struct ScreenLayout: Decodable {
    let screenId: String
    let type: UIComponentType
    let children: [UIComponent]
    let dataSource: RemoteDataSource?

    var id: String { screenId }

    init(
        id: String,
        type: UIComponentType,
        children: [UIComponent],
        dataSource: RemoteDataSource? = nil
    ) {
        self.screenId = id
        self.type = type
        self.children = children
        self.dataSource = dataSource
    }

    private enum CodingKeys: String, CodingKey {
        case screenId
        case id
        case type
        case children
        case dataSource
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        screenId = try container.decodeIfPresent(String.self, forKey: .screenId)
            ?? container.decode(String.self, forKey: .id)
        type = try container.decode(UIComponentType.self, forKey: .type)
        children = try container.decode([UIComponent].self, forKey: .children)
        dataSource = try container.decodeIfPresent(RemoteDataSource.self, forKey: .dataSource)
    }
}

final class RemoteDataSource: Decodable {
    let type: String
    let request: RequestConfig
    let response: ResponseConfig?
    let enrichmentDataSource: RemoteDataSource?

    init(
        type: String,
        request: RequestConfig,
        response: ResponseConfig? = nil,
        enrichmentDataSource: RemoteDataSource? = nil
    ) {
        self.type = type
        self.request = request
        self.response = response
        self.enrichmentDataSource = enrichmentDataSource
    }

    private enum CodingKeys: String, CodingKey {
        case type
        case request
        case response
        case method
        case url
        case headers
        case queryParams
        case timeout
        case responseRoot
        case enrichmentDataSource
    }

    convenience init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let type = try container.decode(String.self, forKey: .type)

        let request: RequestConfig
        if let decodedRequest = try container.decodeIfPresent(RequestConfig.self, forKey: .request) {
            request = decodedRequest
        } else {
            request = RequestConfig(
                method: try container.decode(String.self, forKey: .method),
                url: try container.decode(String.self, forKey: .url),
                headers: try container.decodeIfPresent([String: String].self, forKey: .headers) ?? [:],
                queryParams: try container.decodeIfPresent([String: String].self, forKey: .queryParams) ?? [:],
                timeout: try container.decodeIfPresent(TimeInterval.self, forKey: .timeout)
            )
        }

        let response: ResponseConfig?
        if let decodedResponse = try container.decodeIfPresent(ResponseConfig.self, forKey: .response) {
            response = decodedResponse
        } else if let responseRoot = try container.decodeIfPresent(String.self, forKey: .responseRoot) {
            response = ResponseConfig(root: responseRoot, type: .collection, fieldMapping: FieldMapping())
        } else {
            response = nil
        }

        let enrichmentDataSource = try container.decodeIfPresent(RemoteDataSource.self, forKey: .enrichmentDataSource)
        self.init(type: type, request: request, response: response, enrichmentDataSource: enrichmentDataSource)
    }
}

struct RequestConfig: Decodable {
    let method: String
    let url: String
    let headers: [String: String]
    let queryParams: [String: String]
    let timeout: TimeInterval?

    init(
        method: String,
        url: String,
        headers: [String: String] = [:],
        queryParams: [String: String] = [:],
        timeout: TimeInterval? = nil
    ) {
        self.method = method
        self.url = url
        self.headers = headers
        self.queryParams = queryParams
        self.timeout = timeout
    }
}

struct ResponseConfig: Decodable {
    let root: String?
    let type: ResponseType
    let fieldMapping: FieldMapping

    init(root: String? = nil, type: ResponseType, fieldMapping: FieldMapping = FieldMapping()) {
        self.root = root
        self.type = type
        self.fieldMapping = fieldMapping
    }
}

enum ResponseType: String, Decodable {
    case collection
    case object
}

struct FieldMapping: Decodable {
    let values: [String: String]

    init(values: [String: String] = [:]) {
        self.values = values
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        values = try container.decode([String: String].self)
    }
}

enum UIComponentType: String, Decodable {
    case scroll
    case header
    case list
    case row
    case column
    case text
    case image
    case icon
    case generatedList
}

final class UIComponent: Decodable, Identifiable {
    let id: String
    let type: UIComponentType
    let text: String?
    let title: String?
    let subtitle: String?
    let template: String?
    let titleTemplate: String?
    let subtitleTemplate: String?
    let dataBinding: String?
    let listDataBinding: String?
    let countBinding: String?
    let icon: String?
    let action: String?
    let style: UIStyle?
    let visibility: VisibilityRule?
    let children: [UIComponent]?
    let itemLayout: UIComponent?

    init(
        id: String,
        type: UIComponentType,
        text: String?,
        title: String?,
        subtitle: String?,
        template: String?,
        titleTemplate: String?,
        subtitleTemplate: String?,
        dataBinding: String?,
        listDataBinding: String?,
        countBinding: String?,
        icon: String?,
        action: String?,
        style: UIStyle?,
        visibility: VisibilityRule?,
        children: [UIComponent]?,
        itemLayout: UIComponent?
    ) {
        self.id = id
        self.type = type
        self.text = text
        self.title = title
        self.subtitle = subtitle
        self.template = template
        self.titleTemplate = titleTemplate
        self.subtitleTemplate = subtitleTemplate
        self.dataBinding = dataBinding
        self.listDataBinding = listDataBinding
        self.countBinding = countBinding
        self.icon = icon
        self.action = action
        self.style = style
        self.visibility = visibility
        self.children = children
        self.itemLayout = itemLayout
    }
}

struct VisibilityRule: Decodable {
    let dataBinding: String
    let equals: String?
    let isEmpty: Bool?
    let isNotEmpty: Bool?
}

struct UIStyle: Decodable {
    let padding: Double?
    let horizontalPadding: Double?
    let verticalPadding: Double?
    let spacing: Double?
    let backgroundColor: String?
    let foregroundColor: String?
    let cornerRadius: Double?
    let fontSize: Double?
    let fontWeight: String?
    let lineLimit: Int?
    let frameWidth: Double?
    let frameHeight: Double?
    let alignment: String?
}
