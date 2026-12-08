import Foundation

enum RollStage: String, Codable, CaseIterable {
    case openBack, insert, leader, engage, closeBack, iso, advance, cock, ready, exposed
    case release, rewind, reopen, remove, bag, openCanister, trim, spool, tank, seal, temperature, bath, hang, dry, align, scan, complete
    var title: String {
        switch self {
        case .openBack: return "打开相机后盖"
        case .insert: return "装入胶卷"
        case .leader: return "拉出片头"
        case .engage: return "让片头咬合收片轴"
        case .closeBack: return "合上并锁好后盖"
        case .iso: return "设置感光度"
        case .advance: return "推进到第一张"
        case .cock: return "给快门上弦"
        case .ready: return "测光、对焦，等待曝光"
        case .exposed: return "曝光完成，准备过片"
        case .release: return "解除过片锁定"
        case .rewind: return "收回整卷胶片"
        case .reopen: return "重新打开后盖"
        case .remove: return "取出并收好胶卷"
        case .bag: return "关好暗袋"
        case .openCanister: return "在暗袋内打开胶卷"
        case .trim: return "裁好片头"
        case .spool: return "把胶片盘入片芯"
        case .tank: return "把片芯放进显影罐"
        case .seal: return "盖好罐盖，确保避光"
        case .temperature: return "调节药浴温度"
        case .bath: return "冲洗胶片"
        case .hang: return "夹住胶片，悬挂晾干"
        case .dry: return "等待胶片干燥"
        case .align: return "装入扫描片夹"
        case .scan: return "除尘与逐帧扫描"
        case .complete: return "这卷胶片完成了"
        }
    }
    var cameraLoaded: Bool { Self.allCases.firstIndex(of:self)! <= Self.allCases.firstIndex(of:.remove)! }
    var darkroom: Bool { [.bag,.openCanister,.trim,.spool,.tank,.seal,.temperature,.bath,.hang,.dry].contains(self) }
    var canRewind: Bool { [.ready,.exposed,.advance,.cock].contains(self) }
}
enum RollAction {
    case open, insert, pullLeader, engage, close, setISO, advance, cock, release, turnRewind, reopen, remove
    case closeBag, openCanister, trim, turnSpool, placeTank, seal, setTemperature, pour, invert, prepareDrain, drain, hang, finishDry, align
}
enum BathPhase: String, Codable { case pour, agitate, drain }

struct Exposure: Codable, Equatable {
    var aperture: Double = 16
    var shutter: Double = 1.0/500
    var isoDial: Int = 400
    var sceneEV: Double = 15
    var focus: Double = 1
    var ev100: Double { log2(aperture * aperture / shutter) - log2(Double(isoDial)/100) }
    var meter: Double { sceneEV - ev100 }
    func lightError(stockISO: Int) -> Double {
        sceneEV - log2(aperture * aperture / shutter) + log2(Double(stockISO)/100)
    }
    static let apertures: [Double] = [1.4,2,2.8,4,5.6,8,11,16,22]
    static let shutters: [Double] = [1,0.5,0.25,0.125,1.0/15,1.0/30,1.0/60,1.0/125,1.0/250,1.0/500,1.0/1000,1.0/2000]
    var shutterLabel: String { shutter >= 1 ? "1s" : "1/\(Int((1/shutter).rounded()))" }
}
struct FilmFrame: Identifiable, Codable {
    var id: UUID = UUID()
    var number: Int
    var original: String
    var scan: String?
    var exposure: Exposure
    var date: Date = Date()
    var wipes: Int = 0
    var source: String
}
struct FilmRoll: Identifiable, Codable {
    var id: UUID = UUID()
    var cameraID: String
    var filmID: String
    var capacity: Int
    var created: Date = Date()
    var stage: RollStage = .openBack
    var frames: [FilmFrame] = []
    var exposure = Exposure()
    var turns: Int = 0
    var bathIndex: Int = 0
    var bathPhase: BathPhase = .pour
    var inversions: Int = 0
    var deadline: Date?
    var temperature: Double = 20
    var push: Int = 0
    var camera: CameraModel { .get(cameraID) }
    var stock: FilmStock { .get(filmID) }
    var full: Bool { frames.count >= capacity }
    var bath: Bath? { stock.process.baths.indices.contains(bathIndex) ? stock.process.baths[bathIndex] : nil }
    func remaining(at now: Date = Date()) -> Int { max(0,Int(ceil((deadline ?? now).timeIntervalSince(now)))) }

    mutating func act(_ action: RollAction, now: Date = Date(), accelerated: Bool = false) throws {
        switch (stage, action) {
        case (.openBack,.open): stage = .insert
        case (.insert,.insert): stage = .leader
        case (.leader,.pullLeader): stage = .engage
        case (.engage,.engage): stage = .closeBack
        case (.closeBack,.close): stage = .iso
        case (.iso,.setISO): stage = .advance
        case (.advance,.advance),(.exposed,.advance):
            guard !full else { throw FilmError.message("胶卷已满，请开始收卷。") }
            stage = camera.separateCock ? .cock : .ready
        case (.cock,.cock): stage = .ready
        case (.release,.release): stage = .rewind; turns = 0
        case (.rewind,.turnRewind):
            turns += 1
            if turns >= 5 { stage = .reopen; turns = 0 }
        case (.reopen,.reopen): stage = .remove
        case (.remove,.remove): stage = .bag
        case (.bag,.closeBag): stage = .openCanister
        case (.openCanister,.openCanister): stage = .trim
        case (.trim,.trim): stage = .spool; turns = 0
        case (.spool,.turnSpool):
            turns += 1
            if turns >= 4 { stage = .tank; turns = 0 }
        case (.tank,.placeTank): stage = .seal
        case (.seal,.seal): stage = .temperature
        case (.temperature,.setTemperature):
            guard abs(temperature-stock.process.temperature) < 0.6 else { throw FilmError.message("请把数字水浴调到 \(Int(stock.process.temperature))°C 附近。") }
            stage = .bath
        case (.bath,.pour):
            guard bathPhase == .pour, let bath else { throw FilmError.invalid }
            bathPhase = .agitate; inversions = 0
            deadline = now.addingTimeInterval(accelerated ? 0 : Double(bath.seconds))
        case (.bath,.invert):
            guard bathPhase == .agitate, let bath else { throw FilmError.invalid }
            inversions = min(bath.inversions+3, inversions+1)
        case (.bath,.prepareDrain):
            guard bathPhase == .agitate, let bath, remaining(at:now) == 0, inversions >= bath.inversions else {
                throw FilmError.message("请完成计时与搅动，再准备放液。")
            }
            bathPhase = .drain
        case (.bath,.drain):
            guard bathPhase == .drain else { throw FilmError.invalid }
            bathIndex += 1; inversions = 0; deadline = nil; bathPhase = .pour
            if bathIndex == stock.process.baths.count { stage = .hang }
        case (.hang,.hang): stage = .dry; deadline = now.addingTimeInterval(accelerated ? 0 : 12)
        case (.dry,.finishDry):
            guard remaining(at:now) == 0 else { throw FilmError.message("胶片还在晾干，请稍等。") }
            stage = .align; deadline = nil
        case (.align,.align): stage = .scan
        default: throw FilmError.invalid
        }
    }
    mutating func startRewind() throws {
        guard stage.canRewind, !frames.isEmpty else { throw FilmError.message("请先完成至少一张曝光，再收卷。") }
        stage = .release
    }
    mutating func expose(original: String, source: String) throws {
        guard stage == .ready, !full else { throw FilmError.message("请先装好胶卷、过片并上弦。") }
        frames.append(FilmFrame(number:frames.count+1,original:original,exposure:exposure,source:source))
        stage = .exposed
    }
    mutating func markScanned(frameID: UUID, filename: String) throws {
        guard [.scan,.complete].contains(stage), let index = frames.firstIndex(where:{$0.id == frameID}), frames[index].wipes >= 3 else { throw FilmError.invalid }
        frames[index].scan = filename
        if frames.allSatisfy({$0.scan != nil}) { stage = .complete }
    }
}
struct StudioState: Codable {
    var schema = 1
    var cameraID = "range"
    var filmID = "portrait400"
    var practiceRoll = false
    var rolls: [FilmRoll] = []
    var selectedID: UUID?
    var selectedRoll: FilmRoll? { rolls.first {$0.id == selectedID} }
    var loadedRoll: FilmRoll? { rolls.first {$0.stage.cameraLoaded} }
}
enum FilmError: LocalizedError {
    case message(String), invalid
    var errorDescription: String? {
        switch self { case .message(let text): return text; case .invalid: return "请按当前步骤操作。已有照片和进度保持原样。" }
    }
}
