import XCTest
@testable import AppleContainerDesktop

final class ImageCatalogTests: XCTestCase {
    func testPopularImageCatalogContainsOneHundredUniqueImages() {
        let references = PopularImageCatalog.all.map(\.reference)

        XCTAssertEqual(references.count, 100)
        XCTAssertEqual(Set(references).count, references.count)
    }

    func testMacWarningsProvideCompatibilityReasons() {
        let nonRecommended = PopularImageCatalog.all.filter { !$0.isRecommendedForMac }

        XCTAssertFalse(nonRecommended.isEmpty)
        XCTAssertTrue(nonRecommended.allSatisfy { !($0.macWarning?.isEmpty ?? true) })
    }

    func testBaseImagesUseKeepAliveCommandForGuiRuns() {
        let ubuntu = PopularImageCatalog.all.first { $0.reference == "ubuntu:latest" }

        XCTAssertEqual(ubuntu?.defaultCommand, "sleep infinity")
    }
}
