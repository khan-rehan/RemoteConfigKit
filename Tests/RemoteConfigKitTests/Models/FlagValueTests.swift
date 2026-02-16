import XCTest
@testable import RemoteConfigKit

final class FlagValueTests: XCTestCase {

    private let encoder: JSONEncoder = {
        let e = JSONEncoder()
        e.outputFormatting = .sortedKeys
        return e
    }()
    private let decoder = JSONDecoder()

    // MARK: - Typed Accessors

    func testBoolValueAccessor() {
        XCTAssertEqual(FlagValue.bool(true).boolValue, true)
        XCTAssertNil(FlagValue.string("hello").boolValue)
    }

    func testStringValueAccessor() {
        XCTAssertEqual(FlagValue.string("hello").stringValue, "hello")
        XCTAssertNil(FlagValue.bool(true).stringValue)
    }

    func testIntValueAccessor() {
        XCTAssertEqual(FlagValue.int(42).intValue, 42)
        XCTAssertNil(FlagValue.double(3.14).intValue)
    }

    func testDoubleValueAccessor() {
        XCTAssertEqual(FlagValue.double(3.14).doubleValue, 3.14)
        XCTAssertNil(FlagValue.int(42).doubleValue)
    }

    // MARK: - Codable Round-Trips

    func testBoolCodableRoundTrip() throws {
        let original = FlagValue.bool(true)
        let data = try encoder.encode(original)
        let decoded = try decoder.decode(FlagValue.self, from: data)
        XCTAssertEqual(original, decoded)
    }

    func testStringCodableRoundTrip() throws {
        let original = FlagValue.string("test")
        let data = try encoder.encode(original)
        let decoded = try decoder.decode(FlagValue.self, from: data)
        XCTAssertEqual(original, decoded)
    }

    func testIntCodableRoundTrip() throws {
        let original = FlagValue.int(99)
        let data = try encoder.encode(original)
        let decoded = try decoder.decode(FlagValue.self, from: data)
        XCTAssertEqual(original, decoded)
    }

    func testDoubleCodableRoundTrip() throws {
        let original = FlagValue.double(2.718)
        let data = try encoder.encode(original)
        let decoded = try decoder.decode(FlagValue.self, from: data)
        XCTAssertEqual(original, decoded)
    }

    // MARK: - Hashable

    func testHashableEquality() {
        let a = FlagValue.string("hello")
        let b = FlagValue.string("hello")
        let c = FlagValue.string("world")
        XCTAssertEqual(a, b)
        XCTAssertNotEqual(a, c)
    }
}
