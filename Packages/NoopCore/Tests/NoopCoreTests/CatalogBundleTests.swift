import XCTest
@testable import NoopCore

final class CatalogBundleTests: XCTestCase {
    func testFrenchCoreTextUsesSourceCatalog() {
        XCTAssertEqual(AppLanguage.current, .french)
        XCTAssertNotNil(CoreStringCatalog.bundled)
        XCTAssertEqual(coreText("\(3) aliments"), "3 aliments")
    }
}