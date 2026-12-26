import FoundationModels
import Foundation

enum SchemaBuildError: LocalizedError {
  case unsupportedType(String)
  case malformed(String)

  var errorDescription: String? {
    switch self {
    case .unsupportedType(let type): return "Unsupported schema type: \(type)"
    case .malformed(let message): return "Malformed schema: \(message)"
    }
  }
}

@available(iOS 26, *)
struct OutputSchema: Sendable {
  let generationSchema: GenerationSchema
  fileprivate let order: FieldOrder

  func json(from content: GeneratedContent) -> String {
    order.apply(to: content).jsonString
  }
}

@available(iOS 26, *)
private struct FieldOrder: Sendable {
  let keys: [String]
  var children: [String: FieldOrder] = [:]

  // Snapshots can arrive in a different order. Keep absent fields absent and
  // retain extra fields so JavaScript can reject an invalid final response.
  func apply(to content: GeneratedContent) -> GeneratedContent {
    switch content.kind {
    case .structure(var properties, let currentKeys):
      var present = keys.filter { properties[$0] != nil }
      if present.count != properties.count {
        present += Set(properties.keys).subtracting(keys).sorted()
      }
      if children.isEmpty && present == currentKeys { return content }
      for (key, child) in children {
        if let value = properties[key] {
          properties[key] = child.apply(to: value)
        }
      }
      return GeneratedContent(
        kind: .structure(properties: properties, orderedKeys: present),
        id: content.id
      )
    case .array(let elements):
      return GeneratedContent(kind: .array(elements.map { apply(to: $0) }), id: content.id)
    default:
      return content
    }
  }
}

@available(iOS 26, *)
struct GenerationSchemaBuilder {
  private var orders: ArraySlice<[String]>?
  private var names = Set<String>()

  static func build(properties: [String: Any], rootName: String = "Response") throws -> GenerationSchema {
    try buildOutput(properties: properties, rootName: rootName).generationSchema
  }

  static func buildOutput(
    properties: [String: Any],
    order: [[String]]? = nil,
    rootName: String = "Response"
  ) throws -> OutputSchema {
    var builder = Self(orders: order?[...])
    let (root, fields) = try builder.buildObject(name: rootName, properties: properties)
    if let remaining = builder.orders, !remaining.isEmpty {
      throw SchemaBuildError.malformed("Unexpected field order after '\(rootName)'")
    }
    return try OutputSchema(generationSchema: GenerationSchema(root: root, dependencies: []), order: fields)
  }

  // Foundation Models resolves named definitions across the entire schema.
  // Reserve the parent before descending, including the root and array items.
  private mutating func uniqueName(_ name: String) -> String {
    var candidate = name
    var suffix = 2
    while !names.insert(candidate).inserted {
      candidate = "\(name)_\(suffix)"
      suffix += 1
    }
    return candidate
  }

  // JavaScript sends one list per object in depth-first order. Older builds
  // and tool definitions have no order information.
  private mutating func orderedKeys(name: String, properties: [String: Any]) throws -> [String] {
    guard orders != nil else { return properties.keys.sorted() }
    guard let keys = orders?.popFirst(),
          keys.count == properties.count, Set(keys) == Set(properties.keys) else {
      throw SchemaBuildError.malformed("Field order does not match '\(name)'")
    }
    return keys
  }

  private mutating func buildObject(
    name: String,
    properties: [String: Any]
  ) throws -> (DynamicGenerationSchema, FieldOrder) {
    let schemaName = uniqueName(name)
    let keys = try orderedKeys(name: name, properties: properties)
    var order = FieldOrder(keys: keys)
    let props: [DynamicGenerationSchema.Property] = try keys.map { key in
      guard let field = properties[key] as? [String: Any] else {
        throw SchemaBuildError.malformed("Field '\(key)' must be an object")
      }
      let schema = try buildSchema(name: key, field: field, order: &order.children[key])
      return DynamicGenerationSchema.Property(
        name: key,
        description: field["description"] as? String,
        schema: schema
      )
    }
    return (DynamicGenerationSchema(name: schemaName, properties: props), order)
  }

  private mutating func buildSchema(
    name: String,
    field: [String: Any],
    order: inout FieldOrder?
  ) throws -> DynamicGenerationSchema {
    let type = field["type"] as? String ?? "string"
    switch type {
    case "string":
      if let enumValues = field["enum"] as? [String] {
        return DynamicGenerationSchema(name: uniqueName(name), anyOf: enumValues)
      }
      return DynamicGenerationSchema(type: String.self)
    case "number":
      return DynamicGenerationSchema(type: Double.self)
    case "integer":
      return DynamicGenerationSchema(type: Int.self)
    case "boolean":
      return DynamicGenerationSchema(type: Bool.self)
    case "array":
      guard let items = field["items"] as? [String: Any] else {
        throw SchemaBuildError.malformed("Array field '\(name)' must declare 'items'")
      }
      let itemSchema = try buildSchema(name: "\(name)Item", field: items, order: &order)
      return DynamicGenerationSchema(arrayOf: itemSchema)
    case "object":
      let nested = field["properties"] as? [String: Any] ?? [:]
      let (schema, fields) = try buildObject(name: name, properties: nested)
      order = fields
      return schema
    default:
      throw SchemaBuildError.unsupportedType(type)
    }
  }
}
