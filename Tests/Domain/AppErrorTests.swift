import XCTest
@testable import WeatherActivities

final class AppErrorTests: XCTestCase {

    // MARK: - Equatable

    func test_equatable_sameCase_isEqual() {
        XCTAssertEqual(AppError.networkUnavailable, AppError.networkUnavailable)
        XCTAssertEqual(AppError.cityNotFound, AppError.cityNotFound)
        XCTAssertEqual(AppError.forecastUnavailable, AppError.forecastUnavailable)
        XCTAssertEqual(AppError.invalidResponse, AppError.invalidResponse)
        XCTAssertEqual(AppError.decodingFailed("x"), AppError.decodingFailed("x"))
        XCTAssertEqual(AppError.unknown("y"), AppError.unknown("y"))
    }

    func test_equatable_differentCases_areNotEqual() {
        XCTAssertNotEqual(AppError.networkUnavailable, AppError.cityNotFound)
        XCTAssertNotEqual(AppError.decodingFailed("a"), AppError.decodingFailed("b"))
        XCTAssertNotEqual(AppError.unknown("a"), AppError.unknown("b"))
        XCTAssertNotEqual(AppError.networkUnavailable, AppError.invalidResponse)
    }

    // MARK: - errorDescription (non-nil for every case)

    func test_errorDescription_isNonNil_forAllCases() {
        let allCases: [AppError] = [
            .networkUnavailable, .cityNotFound, .forecastUnavailable,
            .invalidResponse, .decodingFailed("detail"), .unknown("detail")
        ]
        for error in allCases {
            XCTAssertNotNil(error.errorDescription, "\(error) should have a non-nil errorDescription")
            XCTAssertFalse(error.errorDescription!.isEmpty, "\(error) errorDescription should not be empty")
        }
    }

    // MARK: - recoverySuggestion

    func test_recoverySuggestion_isNonNil_forAllCases() {
        let allCases: [AppError] = [
            .networkUnavailable, .cityNotFound, .forecastUnavailable,
            .invalidResponse, .decodingFailed("detail"), .unknown("detail")
        ]
        for error in allCases {
            XCTAssertNotNil(error.recoverySuggestion, "\(error) should have a recoverySuggestion")
        }
    }

    // MARK: - LocalizedError conformance

    func test_localizedError_canBeUsedAsError() {
        let error: Error = AppError.networkUnavailable
        XCTAssertNotNil((error as? LocalizedError)?.errorDescription)
    }

    func test_decodingFailed_withDifferentDetails_areNotEqual() {
        XCTAssertNotEqual(
            AppError.decodingFailed("missing key"),
            AppError.decodingFailed("type mismatch")
        )
    }

    func test_unknown_withDifferentDetails_areNotEqual() {
        XCTAssertNotEqual(
            AppError.unknown("error A"),
            AppError.unknown("error B")
        )
    }
}
