import XCTest
import UIKit
@testable import Emulsion

final class FilmEngineTests: XCTestCase {
    func ready(camera: String = "range",film: String = "portrait400",capacity: Int = 36) throws -> FilmRoll {
        var roll=FilmRoll(cameraID:camera,filmID:film,capacity:capacity)
        for action: RollAction in [.open,.insert,.pullLeader,.engage,.close,.setISO,.advance] {try roll.act(action)}
        if roll.stage == .cock {try roll.act(.cock)}
        return roll
    }
    func testCatalogDiversity() {
        XCTAssertEqual(CameraModel.all.count,8);XCTAssertEqual(FilmStock.all.count,18)
        XCTAssertEqual(Set(CameraModel.all.map(\.id)).count,8)
        XCTAssertEqual(Set(FilmStock.all.map(\.id)).count,18)
        XCTAssertEqual(Set(FilmStock.all.map(\.process)).count,3)
        XCTAssertEqual(CameraModel.get("half").frames,72)
        XCTAssertEqual(CameraModel.get("studio").format,.medium)
    }
    func testCannotSkipLoadingOrExposeTwice() throws {
        var roll=FilmRoll(cameraID:"range",filmID:"portrait400",capacity:36)
        XCTAssertThrowsError(try roll.expose(original:"x.jpg",source:"test"))
        XCTAssertThrowsError(try roll.act(.close))
        roll=try ready()
        try roll.expose(original:"x.jpg",source:"test")
        XCTAssertEqual(roll.frames.count,1)
        XCTAssertThrowsError(try roll.expose(original:"y.jpg",source:"test"))
        try roll.act(.advance);XCTAssertEqual(roll.stage,.ready)
    }
    func testSeparateCockAndFrameLimit() throws {
        var roll=try ready(camera:"studio",capacity:1)
        try roll.expose(original:"x.jpg",source:"test")
        XCTAssertThrowsError(try roll.act(.advance))
        try roll.startRewind();XCTAssertEqual(roll.stage,.release)
        var another=try ready(camera:"studio")
        try another.expose(original:"x.jpg",source:"test");try another.act(.advance)
        XCTAssertEqual(another.stage,.cock)
    }
    func testRewindAndDarkLoadingRequireAllSteps() throws {
        var roll=try ready()
        XCTAssertThrowsError(try roll.startRewind())
        try roll.expose(original:"x.jpg",source:"test");try roll.startRewind();try roll.act(.release)
        for _ in 0..<4 {try roll.act(.turnRewind);XCTAssertEqual(roll.stage,.rewind)}
        try roll.act(.turnRewind);XCTAssertEqual(roll.stage,.reopen)
        for action:RollAction in [.reopen,.remove,.closeBag,.openCanister,.trim] {try roll.act(action)}
        XCTAssertEqual(roll.stage,.spool)
        XCTAssertThrowsError(try roll.act(.pour))
        for _ in 0..<4 {try roll.act(.turnSpool)}
        try roll.act(.placeTank);try roll.act(.seal)
        XCTAssertEqual(roll.stage,.temperature)
    }
    func testAllThreeBathRecipesAndTimedGates() throws {
        for film in ["portrait400","silver400","slide100"] {
            var roll=FilmRoll(cameraID:"range",filmID:film,capacity:36)
            roll.stage = .temperature;roll.temperature=roll.stock.process.temperature
            try roll.act(.setTemperature)
            let origin=Date(timeIntervalSince1970:100)
            for bath in roll.stock.process.baths {
                XCTAssertEqual(roll.bath?.id,bath.id)
                try roll.act(.pour,now:origin)
                XCTAssertThrowsError(try roll.act(.prepareDrain,now:origin))
                for _ in 0..<bath.inversions {try roll.act(.invert)}
                XCTAssertThrowsError(try roll.act(.prepareDrain,now:origin))
                try roll.act(.prepareDrain,now:origin.addingTimeInterval(60))
                try roll.act(.drain)
            }
            XCTAssertEqual(roll.stage,.hang)
            try roll.act(.hang,now:origin)
            XCTAssertThrowsError(try roll.act(.finishDry,now:origin))
            try roll.act(.finishDry,now:origin.addingTimeInterval(20))
            try roll.act(.align);XCTAssertEqual(roll.stage,.scan)
        }
        XCTAssertNotEqual(FilmProcess.color.baths.map(\.id),FilmProcess.slide.baths.map(\.id))
    }
    func testWrongTemperatureAndEarlyScanBlocked() throws {
        var roll=FilmRoll(cameraID:"range",filmID:"portrait400",capacity:36)
        roll.stage = .temperature
        XCTAssertThrowsError(try roll.act(.setTemperature))
        XCTAssertThrowsError(try roll.markScanned(frameID:UUID(),filename:"bad.jpg"))
    }
    func testPersistenceKeepsPendingBathAndOriginal() throws {
        var roll=try ready()
        try roll.expose(original:"immutable-original.jpg",source:"test")
        roll.stage = .bath;roll.deadline=Date(timeIntervalSince1970:500);roll.bathPhase = .agitate;roll.inversions=2
        var state=StudioState();state.rolls=[roll];state.selectedID=roll.id
        let restored=try JSONDecoder().decode(StudioState.self,from:JSONEncoder().encode(state))
        XCTAssertEqual(restored.selectedRoll?.frames[0].original,"immutable-original.jpg")
        XCTAssertEqual(restored.selectedRoll?.deadline,roll.deadline)
        XCTAssertEqual(restored.selectedRoll?.inversions,2)
    }
    func testMeterAndFilmSensitivityAreSeparate() {
        var exposure=Exposure()
        XCTAssertEqual(exposure.lightError(stockISO:400),0,accuracy:0.1)
        let actual=exposure.lightError(stockISO:400)
        exposure.isoDial=100
        XCTAssertEqual(exposure.lightError(stockISO:400),actual)
        XCTAssertEqual(exposure.meter,-2,accuracy:0.1)
    }
    func testRenderProducesCroppedPhotoAndDistinctStocks() throws {
        let input=try FilmImaging.encode(FilmImaging.practiceImage())
        let url=FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString+".jpg")
        try input.write(to:url);defer{try? FileManager.default.removeItem(at:url)}
        let color=try FilmImaging.render(url:url,stock:.get("portrait400"),aspect:1,exposure:Exposure(),push:0,scanEV:0,warmth:0,seed:1)
        let mono=try FilmImaging.render(url:url,stock:.get("silver400"),aspect:1,exposure:Exposure(),push:0,scanEV:0,warmth:0,seed:1)
        XCTAssertNotEqual(color,mono)
        let image=try XCTUnwrap(UIImage(data:color))
        XCTAssertEqual(image.size.width,image.size.height,accuracy:2)
    }
}
