import SwiftUI

enum StudioDisk {
    static var root: URL {
        FileManager.default.urls(for:.applicationSupportDirectory,in:.userDomainMask)[0].appendingPathComponent("Emulsion",isDirectory:true)
    }
    static func prepare() throws {
        try FileManager.default.createDirectory(at:root,withIntermediateDirectories:true)
        var url = root; var values = URLResourceValues(); values.isExcludedFromBackup = true
        try url.setResourceValues(values)
    }
    static func load() throws -> StudioState {
        let file = root.appendingPathComponent("studio.json")
        guard FileManager.default.fileExists(atPath:file.path) else { return StudioState() }
        let value = try JSONDecoder().decode(StudioState.self,from:Data(contentsOf:file))
        guard value.schema == 1, Set(value.rolls.map(\.id)).count == value.rolls.count,
              value.rolls.filter({$0.stage.cameraLoaded}).count <= 1 else { throw FilmError.message("档案版本或结构无法识别。") }
        return value
    }
    static func save(_ state: StudioState) throws {
        try prepare()
        try JSONEncoder().encode(state).write(to:root.appendingPathComponent("studio.json"),options:[.atomic,.completeFileProtectionUntilFirstUserAuthentication])
    }
    static func url(_ name: String) -> URL { root.appendingPathComponent(name) }
}

@MainActor final class StudioStore: ObservableObject {
    @Published private(set) var state = StudioState()
    @Published var error: String?
    @Published var notice: String?
    @Published private(set) var busy = false
    private var readable = true
    var roll: FilmRoll? { state.selectedRoll }
    var fastTesting: Bool {
        #if DEBUG
        return ProcessInfo.processInfo.arguments.contains("--ui-test-fast")
        #else
        return false
        #endif
    }
    init() {
        do { state = try StudioDisk.load() }
        catch { readable = false; self.error = "档案读取失败，不会覆盖已有文件。\(error.localizedDescription)" }
    }
    @discardableResult private func change(_ operation: (inout StudioState) throws -> Void) -> Bool {
        guard readable else { error = "已有档案无法读取，已暂停写入以保留照片。"; return false }
        do {
            var candidate = state
            try operation(&candidate)
            try StudioDisk.save(candidate)
            state = candidate
            return true
        } catch { self.error = error.localizedDescription; return false }
    }
    @discardableResult func updateRoll(_ operation: (inout FilmRoll) throws -> Void) -> Bool {
        guard !busy else { return false }
        return change { state in
            guard let index = state.rolls.firstIndex(where:{$0.id == state.selectedID}) else { throw FilmError.invalid }
            try operation(&state.rolls[index])
        }
    }
    func selectCamera(_ id: String) {
        guard !busy else { return }
        change { state in
            guard state.loadedRoll == nil else { throw FilmError.message("当前相机里还有胶卷。请先收卷并取出，再换机。") }
            state.cameraID = id
        }
    }
    func selectFilm(_ id: String) { guard !busy else { return }; change {$0.filmID = id} }
    func setPractice(_ value: Bool) { change {$0.practiceRoll = value} }
    func selectRoll(_ id: UUID) { guard !busy else { return }; change {$0.selectedID = id} }
    func newRoll() {
        guard !busy else { return }
        change { state in
            guard state.loadedRoll == nil else { throw FilmError.message("请先取出相机里的胶卷。") }
            let camera = CameraModel.get(state.cameraID), stock = FilmStock.get(state.filmID)
            var roll = FilmRoll(cameraID:camera.id,filmID:stock.id,capacity:state.practiceRoll ? 6 : camera.frames)
            roll.exposure.isoDial = stock.iso
            roll.temperature = stock.process == .mono ? 18 : 35
            state.rolls.append(roll); state.selectedID = roll.id
        }
    }
    func act(_ action: RollAction) {
        let fast = fastTesting
        if updateRoll({try $0.act(action,accelerated:fast)}) { UIImpactFeedbackGenerator(style:.light).impactOccurred() }
    }
    func rewind() { updateRoll {try $0.startRewind()} }
    func setExposure(_ exposure: Exposure) { updateRoll {$0.exposure = exposure} }
    func setTemperature(_ value: Double) { updateRoll {$0.temperature = value} }
    func setPush(_ value: Int) { updateRoll {$0.push = value} }
    func capture(image: UIImage, source: String) async {
        guard !busy, let roll, roll.stage == .ready, !roll.full else { error = "请先过片并上弦。"; return }
        busy = true
        let rollID = roll.id
        let name = "original-\(UUID().uuidString).jpg"
        do {
            let data = try await Task.detached(priority:.userInitiated) { try FilmImaging.encode(image) }.value
            try StudioDisk.prepare()
            try data.write(to:StudioDisk.url(name),options:[.atomic,.completeFileProtectionUntilFirstUserAuthentication])
            let committed = change { state in
                guard let index = state.rolls.firstIndex(where:{$0.id == rollID}) else { throw FilmError.invalid }
                try state.rolls[index].expose(original:name,source:source)
            }
            if !committed { try? FileManager.default.removeItem(at:StudioDisk.url(name)) }
            else { notice = "第 \(roll.frames.count+1) 张已曝光。影像留在潜影里，冲洗扫描后揭晓。" }
        } catch { self.error = "照片未能保存，未消耗胶片：\(error.localizedDescription)" }
        busy = false
    }
    func wipe(_ frameID: UUID) {
        updateRoll { roll in
            guard [.scan,.complete].contains(roll.stage), let index = roll.frames.firstIndex(where:{$0.id == frameID}) else { throw FilmError.invalid }
            roll.frames[index].wipes = min(3,roll.frames[index].wipes+1)
        }
    }
    func scan(_ frameID: UUID, exposure: Double, warmth: Double) async {
        guard !busy, let roll, [.scan,.complete].contains(roll.stage),
              let frame = roll.frames.first(where:{$0.id == frameID}), frame.wipes >= 3 else { error = "先装好底片，再擦拭三次除尘。"; return }
        busy = true
        let name = "scan-\(frame.id.uuidString).jpg"
        do {
            let original = StudioDisk.url(frame.original)
            let data = try await Task.detached(priority:.userInitiated) {
                try FilmImaging.render(url:original,stock:roll.stock,aspect:roll.camera.aspect,
                    exposure:frame.exposure,push:roll.push,scanEV:exposure,warmth:warmth,seed:frame.number)
            }.value
            try data.write(to:StudioDisk.url(name),options:[.atomic,.completeFileProtectionUntilFirstUserAuthentication])
            let rollID = roll.id
            if change({ state in
                guard let index = state.rolls.firstIndex(where:{$0.id == rollID}) else { throw FilmError.invalid }
                try state.rolls[index].markScanned(frameID:frameID,filename:name)
            }) { notice = "第 \(frame.number) 张扫描完成，可以查看与导出。" }
        } catch { self.error = "扫描未完成，原片仍保留：\(error.localizedDescription)" }
        busy = false
    }
}
