import SwiftUI

struct RendererActions {
    let onAction: (String, [String: Any]) -> Void
    let onMove: (String, IndexSet, Int) -> Void
}

struct RenderContext {
    let root: [String: Any]
    let current: [String: Any]

    init(root: [String: Any], current: [String: Any]? = nil) {
        self.root = root
        self.current = current ?? root
    }

    func value(for path: String?) -> Any? {
        guard let path else { return nil }
        return lookup(path: path, in: current) ?? lookup(path: path, in: root)
    }

    func string(for path: String?) -> String? {
        guard let value = value(for: path) else { return nil }

        if let string = value as? String {
            return string
        }
        if let int = value as? Int {
            return String(int)
        }
        if let double = value as? Double {
            return String(double)
        }
        if let bool = value as? Bool {
            return bool ? "true" : "false"
        }
        return nil
    }

    func array(for path: String?) -> [[String: Any]] {
        guard let value = value(for: path) else { return [] }
        if let array = value as? [[String: Any]] {
            return array
        }
        if let array = value as? [Any] {
            return array.compactMap { $0 as? [String: Any] }
        }
        return []
    }

    func int(for path: String?) -> Int? {
        if let int = value(for: path) as? Int {
            return int
        }
        if let string = string(for: path) {
            return Int(string)
        }
        return nil
    }

    func renderedTemplate(_ template: String?) -> String? {
        guard let template else { return nil }

        let pattern = #"\{\{([a-zA-Z0-9_.]+)\}\}"#
        guard let regex = try? NSRegularExpression(pattern: pattern) else {
            return template
        }

        var result = template
        let matches = regex.matches(
            in: template,
            range: NSRange(template.startIndex..<template.endIndex, in: template)
        ).reversed()

        for match in matches {
            guard let fullRange = Range(match.range(at: 0), in: result),
                  let keyRange = Range(match.range(at: 1), in: result) else {
                continue
            }

            let key = String(result[keyRange])
            let replacement = string(for: key) ?? ""
            result.replaceSubrange(fullRange, with: replacement)
        }

        return result
    }

    func merged(with object: [String: Any]) -> RenderContext {
        RenderContext(root: root, current: object)
    }

    private func lookup(path: String, in object: [String: Any]) -> Any? {
        path.split(separator: ".").reduce(Optional<Any>(object)) { partialResult, key in
            if let dictionary = partialResult as? [String: Any] {
                return dictionary[String(key)]
            }
            return nil
        }
    }
}

struct DynamicRenderer: View {
    let component: UIComponent
    let context: RenderContext
    let actions: RendererActions

    var body: some View {
        rendered(component: component, context: context)
    }

    private func rendered(component: UIComponent, context: RenderContext) -> AnyView {
        guard isVisible(component.visibility, context: context) else {
            return AnyView(EmptyView())
        }

        switch component.type {
        case .scroll:
            return AnyView(
                ScrollView(.vertical, showsIndicators: false) {
                    childStack(for: component.children, context: context)
                }
                .background(color(named: component.style?.backgroundColor).ignoresSafeArea())
            )

        case .header:
            return AnyView(
                VStack(alignment: .leading, spacing: component.style?.spacing ?? 8) {
                    if let title = context.renderedTemplate(component.titleTemplate)
                        ?? component.title
                        ?? resolvedText(component: component, context: context) {
                        Text(title)
                            .font(font(size: component.style?.fontSize ?? 28, weight: component.style?.fontWeight ?? "bold"))
                            .foregroundStyle(color(named: component.style?.foregroundColor) ?? .white)
                    }

                    if let subtitle = context.renderedTemplate(component.subtitleTemplate) ?? component.subtitle {
                        Text(subtitle)
                            .font(.system(size: 15, weight: .medium))
                            .foregroundStyle(color(named: "secondaryText") ?? .gray)
                    }
                }
                .frame(maxWidth: .infinity, alignment: alignment(component.style?.alignment))
                .applyStyle(component.style)
            )

        case .list:
            return AnyView(
                VStack(spacing: component.style?.spacing ?? 14) {
                    ForEach(Array(context.array(for: component.listDataBinding).enumerated()), id: \.offset) { _, item in
                        if let itemLayout = component.itemLayout {
                            rendered(component: itemLayout, context: context.merged(with: item))
                                .contentShape(Rectangle())
                                .onTapGesture {
                                    if let action = component.action {
                                        actions.onAction(action, item)
                                    }
                                }
                        }
                    }
                }
                .applyStyle(component.style)
            )

        case .generatedList:
            return AnyView(
                VStack(spacing: component.style?.spacing ?? 10) {
                    ForEach(0..<max(context.int(for: component.countBinding) ?? 0, 0), id: \.self) { index in
                        if let itemLayout = component.itemLayout {
                            rendered(component: itemLayout, context: generatedContext(from: context, index: index))
                        }
                    }
                }
                .applyStyle(component.style)
            )

        case .row:
            return AnyView(
                HStack(alignment: .top, spacing: component.style?.spacing ?? 12) {
                    childStack(for: component.children, context: context)
                }
                .frame(maxWidth: .infinity, alignment: alignment(component.style?.alignment))
                .applyStyle(component.style)
            )

        case .column:
            return AnyView(
                VStack(alignment: .leading, spacing: component.style?.spacing ?? 12) {
                    childStack(for: component.children, context: context)
                }
                .frame(maxWidth: .infinity, alignment: alignment(component.style?.alignment))
                .applyStyle(component.style)
            )

        case .text:
            guard let text = resolvedText(component: component, context: context) else {
                return AnyView(EmptyView())
            }

            return AnyView(
                Text(text)
                    .font(font(size: component.style?.fontSize ?? 16, weight: component.style?.fontWeight ?? "regular"))
                    .foregroundStyle(color(named: component.style?.foregroundColor) ?? .white)
                    .lineLimit(component.style?.lineLimit)
                    .frame(maxWidth: .infinity, alignment: alignment(component.style?.alignment))
                    .applyStyle(component.style)
            )

        case .image:
            return AnyView(
                AsyncImage(url: URL(string: context.string(for: component.dataBinding) ?? "")) { phase in
                    switch phase {
                    case .success(let image):
                        image
                            .resizable()
                            .scaledToFill()
                    default:
                        ZStack {
                            RoundedRectangle(cornerRadius: component.style?.cornerRadius ?? 14)
                                .fill(color(named: "surface") ?? .gray.opacity(0.25))
                            Image(systemName: "tv")
                                .font(.system(size: 24, weight: .semibold))
                                .foregroundStyle(color(named: "secondaryText") ?? .gray)
                        }
                    }
                }
                .frame(width: cgFloat(component.style?.frameWidth ?? nil), height: cgFloat(component.style?.frameHeight ?? nil))
                .clipShape(RoundedRectangle(cornerRadius: component.style?.cornerRadius ?? 16))
                .applyStyle(component.style)
            )

        case .icon:
            return AnyView(
                Image(systemName: component.icon ?? "circle.fill")
                    .font(.system(size: component.style?.fontSize ?? 14, weight: .semibold))
                    .foregroundStyle(color(named: component.style?.foregroundColor) ?? .white)
                    .frame(width: cgFloat(component.style?.frameWidth ?? nil), height: cgFloat(component.style?.frameHeight ?? nil))
                    .applyStyle(component.style)
            )
        }
    }

    private func childStack(for children: [UIComponent]?, context: RenderContext) -> AnyView {
        AnyView(
            ForEach(children ?? []) { child in
                rendered(component: child, context: context)
            }
        )
    }

    private func resolvedText(component: UIComponent, context: RenderContext) -> String? {
        context.renderedTemplate(component.template) ?? context.string(for: component.dataBinding) ?? component.text
    }

    private func generatedContext(from context: RenderContext, index: Int) -> RenderContext {
        var generatedItem = context.current
        generatedItem["seasonNumber"] = index + 1
        return context.merged(with: generatedItem)
    }

    private func isVisible(_ rule: VisibilityRule?, context: RenderContext) -> Bool {
        guard let rule else { return true }
        let value = context.string(for: rule.dataBinding) ?? ""

        if rule.isNotEmpty == true {
            return value.isEmpty == false
        }
        if rule.isEmpty == true {
            return value.isEmpty
        }
        if let equals = rule.equals {
            return value == equals
        }
        return true
    }

    private func alignment(_ value: String?) -> Alignment {
        switch value {
        case "center":
            return .center
        case "trailing":
            return .trailing
        default:
            return .leading
        }
    }

    private func font(size: Double, weight: String) -> Font {
        let resolvedWeight: Font.Weight
        switch weight {
        case "bold":
            resolvedWeight = .bold
        case "semibold":
            resolvedWeight = .semibold
        case "medium":
            resolvedWeight = .medium
        default:
            resolvedWeight = .regular
        }
        return .system(size: size, weight: resolvedWeight, design: .rounded)
    }

    private func cgFloat(_ value: Double?) -> CGFloat? {
        guard let value else { return nil }
        return CGFloat(value)
    }

    private func color(named name: String?) -> Color? {
        switch name {
        case "screenBackground":
            return Color(red: 0.05, green: 0.06, blue: 0.09)
        case "surface":
            return Color(red: 0.11, green: 0.13, blue: 0.18)
        case "cardBackground":
            return Color(red: 0.14, green: 0.16, blue: 0.22)
        case "primaryText":
            return Color(red: 0.95, green: 0.96, blue: 0.98)
        case "secondaryText":
            return Color(red: 0.60, green: 0.67, blue: 0.77)
        case "accent":
            return Color(red: 0.91, green: 0.32, blue: 0.35)
        default:
            return nil
        }
    }
}

private extension View {
    func applyStyle(_ style: UIStyle?) -> some View {
        self
            .padding(.horizontal, style?.horizontalPadding ?? 0)
            .padding(.vertical, style?.verticalPadding ?? 0)
            .padding(style?.padding ?? 0)
            .background(
                RoundedRectangle(cornerRadius: style?.cornerRadius ?? 0)
                    .fill(backgroundColor(style?.backgroundColor))
            )
    }

    private func backgroundColor(_ name: String?) -> Color {
        switch name {
        case "screenBackground":
            return Color(red: 0.05, green: 0.06, blue: 0.09)
        case "surface":
            return Color(red: 0.11, green: 0.13, blue: 0.18)
        case "cardBackground":
            return Color(red: 0.14, green: 0.16, blue: 0.22)
        default:
            return .clear
        }
    }
}
