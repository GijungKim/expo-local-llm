import Foundation
import FoundationModels
import Testing

// Inspect the schema that reaches Apple's decoder, including its references.
private final class EncodedSchema: Decodable {
  let properties: [String: EncodedSchema]?
  let items: EncodedSchema?
  let reference: String?
  let definitions: [String: EncodedSchema]?
  let order: [String]?

  enum CodingKeys: String, CodingKey {
    case properties, items
    case reference = "$ref"
    case definitions = "$defs"
    case order = "x-order"
  }

  func keys(at path: String...) throws -> [String] {
    var node = self
    for key in path {
      node = try #require(node.properties?[key])
      while let item = node.items { node = item }
      if let reference = node.reference {
        let name = try #require(reference.split(separator: "/").last)
        node = try #require(definitions?[String(name)])
      }
    }
    return try #require(node.order)
  }
}

private func inspect(_ schema: GenerationSchema) throws -> EncodedSchema {
  try JSONDecoder().decode(EncodedSchema.self, from: JSONEncoder().encode(schema))
}

private let text = ["type": "string"]

private func object(_ fields: [String: Any]) -> [String: Any] {
  ["type": "object", "properties": fields]
}

@Test func repeatedNamesAndArrayItemsHaveIndependentDefinitions() throws {
  let schema = try inspect(GenerationSchemaBuilder.build(properties: [
    "home": object(["address": object(["street": text, "city": text])]),
    "office": object(["address": object(["building": text, "floor": text])]),
    "Response": object(["status": text]),
    "address_2": object(["region": text]),
    "rows": ["type": "array", "items": object(["title": text])],
    "rowsItem": object(["count": text]),
  ]))
  #expect(try schema.keys(at: "home", "address") == ["city", "street"])
  #expect(try schema.keys(at: "office", "address") == ["building", "floor"])
  #expect(try schema.keys(at: "Response") == ["status"])
  #expect(try schema.keys(at: "address_2") == ["region"])
  #expect(try schema.keys(at: "rows") == ["title"])
  #expect(try schema.keys(at: "rowsItem") == ["count"])
}

@Test func schemaAndSnapshotsFollowTheDeclaredOrder() throws {
  let fields: [String: Any] = [
    "reasoning": text,
    "rows": ["type": "array", "items": object(["z": text, "a": text])],
    "answer": text,
  ]
  let output = try GenerationSchemaBuilder.buildOutput(
    properties: fields,
    order: [["reasoning", "rows", "answer"], ["z", "a"]]
  )
  let schema = try inspect(output.generationSchema)
  #expect(try schema.keys() == ["reasoning", "rows", "answer"])
  #expect(try schema.keys(at: "rows") == ["z", "a"])

  let row = GeneratedContent(properties: ["a": "second", "z": "first"])
  let partial = GeneratedContent(properties: ["rows": [row], "reasoning": "why"])
  let final = GeneratedContent(properties: ["answer": "yes", "rows": [row, row], "reasoning": "why"])
  let ordered = GeneratedContent(properties: ["z": "first", "a": "second"])
  let expectedPartial = GeneratedContent(properties: ["reasoning": "why", "rows": [ordered]])
  let expectedFinal = GeneratedContent(properties: [
    "reasoning": "why", "rows": [ordered, ordered], "answer": "yes",
  ])
  #expect(output.json(from: partial) == expectedPartial.jsonString)
  #expect(output.json(from: final) == expectedFinal.jsonString)
}

@Test func siblingObjectsCanDeclareTheSameKeysInDifferentOrders() throws {
  let fields = object(["first": text, "last": text])
  let output = try GenerationSchemaBuilder.buildOutput(
    properties: ["left": object(["name": fields]), "right": object(["name": fields])],
    order: [["right", "left"], ["name"], ["last", "first"], ["name"], ["first", "last"]]
  )
  let schema = try inspect(output.generationSchema)
  #expect(try schema.keys(at: "right", "name") == ["last", "first"])
  #expect(try schema.keys(at: "left", "name") == ["first", "last"])
}

@Test(arguments: [
  [["a", "a"]],
  [["a", "other"]],
  [["a", "b"]],
  [["a", "b"], ["child"], ["extra"]],
])
func mismatchedOrderCannotDropOrDuplicateFields(order: [[String]]) {
  #expect(throws: SchemaBuildError.self) {
    try GenerationSchemaBuilder.buildOutput(
      properties: ["a": text, "b": object(["child": text])],
      order: order
    )
  }
}

@Test func snapshotsPreserveEscapesAndUnexpectedFieldsForValidation() throws {
  let key = "a\"b\\c"
  let output = try GenerationSchemaBuilder.buildOutput(properties: [key: text], order: [[key]])
  let content = GeneratedContent(properties: ["extra": true, key: "line\nbreak"])
  let result = try GeneratedContent(json: output.json(from: content))
  #expect(try result.value(String.self, forProperty: key) == "line\nbreak")
  #expect(try result.value(Bool.self, forProperty: "extra"))
}
