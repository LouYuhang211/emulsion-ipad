import Foundation

enum FilmProcess: String, Codable, CaseIterable {
    case color = "C-41", mono = "黑白", slide = "E-6"
    var temperature: Double { self == .mono ? 20 : 38 }
    var baths: [Bath] {
        switch self {
        case .mono: return [.init("developer", "显影", "形成银影像", 12, 3), .init("stop", "停显", "终止显影", 5, 2), .init("fixer", "定影", "固定影像", 9, 3), .init("wash", "水洗", "去除残余药液", 7, 3), .init("rinse", "润湿", "帮助均匀干燥", 4, 1)]
        case .color: return [.init("developer", "彩色显影", "形成染料影像", 12, 3), .init("bleach", "漂白", "转换影像中的金属银", 9, 3), .init("wash", "中间水洗", "分隔药浴", 5, 2), .init("fixer", "定影", "移除卤化银", 9, 3), .init("wash", "最终水洗", "去除残留药液", 7, 3), .init("rinse", "最终漂洗", "准备晾干", 4, 1)]
        case .slide: return [.init("first", "首显", "首先形成银负像", 12, 3), .init("wash", "首显水洗", "分隔首显与反转", 5, 2), .init("reversal", "反转浴", "为后续正像形成做准备", 6, 2), .init("developer", "彩色显影", "形成正像染料", 12, 3), .init("prebleach", "预漂白", "准备漂白", 5, 2), .init("bleach", "漂白", "转换金属银", 9, 3), .init("fixer", "定影", "去除卤化银", 9, 3), .init("wash", "最终水洗", "清洁胶片", 7, 3), .init("rinse", "最终漂洗", "准备晾干", 4, 1)]
        }
    }
}
struct Bath: Identifiable {
    var id: String; var name: String; var explanation: String; var seconds: Int; var inversions: Int
    init(_ id: String, _ name: String, _ explanation: String, _ seconds: Int, _ inversions: Int) {
        self.id = id; self.name = name; self.explanation = explanation; self.seconds = seconds; self.inversions = inversions
    }
}
enum FilmFormat: String, Codable { case small = "135", medium = "120" }
struct CameraModel: Identifiable {
    var id: String; var name: String; var subtitle: String; var format: FilmFormat
    var aspect: Double; var frames: Int; var separateCock: Bool; var accent: String; var body: String
    var advanceLabel: String; var rewindLabel: String
    static let all: [CameraModel] = [
        .init(id:"range",name:"LUMEN M",subtitle:"机械旁轴 · 35mm",format:.small,aspect:1.5,frames:36,separateCock:false,accent:"brass",body:"range",advanceLabel:"扳动过片杆",rewindLabel:"旋转回卷旋钮"),
        .init(id:"slr",name:"ATLAS S",subtitle:"机械单反 · 35mm",format:.small,aspect:1.5,frames:36,separateCock:false,accent:"silver",body:"slr",advanceLabel:"扳动过片杆",rewindLabel:"旋转回卷旋钮"),
        .init(id:"compact",name:"POCKET 38",subtitle:"电动便携 · 35mm",format:.small,aspect:1.5,frames:36,separateCock:false,accent:"orange",body:"compact",advanceLabel:"启动电动过片",rewindLabel:"启动回卷马达"),
        .init(id:"half",name:"HALF DAY",subtitle:"半格相机 · 18×24",format:.small,aspect:0.75,frames:72,separateCock:false,accent:"mint",body:"compact",advanceLabel:"拨动半格过片轮",rewindLabel:"旋转回卷旋钮"),
        .init(id:"pano",name:"HORIZON W",subtitle:"宽幅相机 · 65×24 风格",format:.small,aspect:2.7,frames:20,separateCock:false,accent:"silver",body:"range",advanceLabel:"拨动宽幅过片杆",rewindLabel:"旋转回卷旋钮"),
        .init(id:"tlr",name:"TWIN 6",subtitle:"双镜反光 · 6×6",format:.medium,aspect:1,frames:12,separateCock:true,accent:"brass",body:"tlr",advanceLabel:"转动120过片轮",rewindLabel:"将背纸卷上收片轴"),
        .init(id:"cube",name:"CUBE 66",subtitle:"模块化单反 · 6×6",format:.medium,aspect:1,frames:12,separateCock:false,accent:"silver",body:"cube",advanceLabel:"转动上弦过片摇柄",rewindLabel:"将背纸卷上收片轴"),
        .init(id:"studio",name:"STUDIO 67",subtitle:"独立上弦 · 6×7",format:.medium,aspect:7.0/6.0,frames:10,separateCock:true,accent:"orange",body:"cube",advanceLabel:"推进120胶片",rewindLabel:"将背纸卷上收片轴")
    ]
    static func get(_ id: String) -> CameraModel { all.first { $0.id == id } ?? all[0] }
}
struct FilmStock: Identifiable {
    var id: String; var name: String; var iso: Int; var process: FilmProcess
    var family: String; var description: String; var tint: Double; var saturation: Double
    var contrast: Double; var grain: Double; var halation: Double
    static let all: [FilmStock] = [
        .init(id:"amber200",name:"AMBER 200",iso:200,process:.color,family:"暖调彩负",description:"蜂蜜高光，柔和青影。",tint:0.24,saturation:0.94,contrast:1.04,grain:0.12,halation:0.05),
        .init(id:"portrait160",name:"PORTRAIT 160",iso:160,process:.color,family:"人像彩负",description:"克制饱和，细腻肤色。",tint:0.10,saturation:0.84,contrast:0.93,grain:0.06,halation:0.02),
        .init(id:"portrait400",name:"PORTRAIT 400",iso:400,process:.color,family:"人像彩负",description:"宽容柔和，奶油色高光。",tint:0.15,saturation:0.88,contrast:0.96,grain:0.13,halation:0.04),
        .init(id:"daylight100",name:"DAYLIGHT 100",iso:100,process:.color,family:"日光彩负",description:"清透蓝绿，细颗粒。",tint:-0.09,saturation:1.08,contrast:1.06,grain:0.05,halation:0.01),
        .init(id:"street400",name:"STREET 400",iso:400,process:.color,family:"街头彩负",description:"浓郁红黄，明显颗粒。",tint:0.17,saturation:1.13,contrast:1.12,grain:0.18,halation:0.05),
        .init(id:"night800",name:"NIGHT 800T",iso:800,process:.color,family:"夜景彩负",description:"冷调阴影，红色光晕。",tint:-0.30,saturation:0.91,contrast:1.10,grain:0.24,halation:0.20),
        .init(id:"pastel400",name:"PASTEL 400",iso:400,process:.color,family:"柔彩彩负",description:"低反差，轻盈粉调。",tint:0.12,saturation:0.72,contrast:0.84,grain:0.14,halation:0.06),
        .init(id:"forest200",name:"FOREST 200",iso:200,process:.color,family:"冷绿彩负",description:"偏绿阴影，温和高光。",tint:-0.17,saturation:1.02,contrast:0.98,grain:0.11,halation:0.03),
        .init(id:"expired100",name:"FADED 100",iso:100,process:.color,family:"褪色风格",description:"抬起黑位，偏色与雾感。",tint:0.35,saturation:0.65,contrast:0.78,grain:0.22,halation:0.10),
        .init(id:"silver50",name:"SILVER 50",iso:50,process:.mono,family:"细粒黑白",description:"清晰层次，平滑灰阶。",tint:0,saturation:0,contrast:1.12,grain:0.04,halation:0),
        .init(id:"silver100",name:"SILVER 100",iso:100,process:.mono,family:"经典黑白",description:"均衡反差，细致纹理。",tint:0,saturation:0,contrast:1.08,grain:0.09,halation:0),
        .init(id:"silver400",name:"SILVER 400",iso:400,process:.mono,family:"纪实黑白",description:"扎实黑位，银盐颗粒。",tint:0,saturation:0,contrast:1.18,grain:0.19,halation:0.02),
        .init(id:"silver3200",name:"SILVER 3200",iso:3200,process:.mono,family:"高感黑白",description:"粗颗粒，深夜的反差。",tint:0,saturation:0,contrast:1.24,grain:0.36,halation:0.08),
        .init(id:"ortho80",name:"ORTHO 80",iso:80,process:.mono,family:"正色风格",description:"压暗暖色，清冷银影。",tint:-0.10,saturation:0,contrast:1.20,grain:0.08,halation:0),
        .init(id:"slide50",name:"CHROME 50",iso:50,process:.slide,family:"鲜艳反转",description:"饱和色彩，锐利反差。",tint:0.03,saturation:1.35,contrast:1.25,grain:0.04,halation:0.01),
        .init(id:"slide100",name:"CHROME 100",iso:100,process:.slide,family:"自然反转",description:"中性透明，清晰蓝调。",tint:-0.12,saturation:1.12,contrast:1.19,grain:0.05,halation:0.01),
        .init(id:"slide400",name:"CHROME 400",iso:400,process:.slide,family:"高感反转",description:"鲜明层次，颗粒质感。",tint:-0.05,saturation:1.16,contrast:1.27,grain:0.20,halation:0.04),
        .init(id:"sunset100",name:"SUNSET 100",iso:100,process:.slide,family:"暖调反转",description:"金黄与深红的黄昏。",tint:0.30,saturation:1.25,contrast:1.21,grain:0.07,halation:0.05)
    ]
    static func get(_ id: String) -> FilmStock { all.first { $0.id == id } ?? all[2] }
}
