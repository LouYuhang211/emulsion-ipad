import SwiftUI

struct GearShelf: View {
    @EnvironmentObject private var store: StudioStore
    var startRoll: () -> Void
    @State private var category = "相机"
    @State private var process: FilmProcess?
    var body: some View {
        GeometryReader {geometry in
            ScrollView {
                VStack(alignment:.leading,spacing:24) {
                    Text("CHOOSE YOUR INSTRUMENT.").font(.system(.caption,design:.monospaced)).tracking(3).foregroundStyle(LabColor.brass)
                    Text("换一台相机，换一种观看方式。").font(.system(.title,design:.serif,weight:.medium))
                    Picker("器材",selection:$category){Text("8款相机").tag("相机");Text("18种胶片").tag("胶片")}
                        .pickerStyle(.segmented).accessibilityIdentifier("gearCategory")
                    if category == "相机" {
                        Text("原创机型，分别模拟不同画幅与操作。收卷取出之后可以换机。")
                            .foregroundStyle(LabColor.muted)
                        LazyVGrid(columns:Array(repeating:GridItem(.flexible(minimum:0),spacing:18),count:geometry.size.width > 800 ? 2 : 1),spacing:18) {
                            ForEach(CameraModel.all){camera in
                                Button {store.selectCamera(camera.id)} label:{
                                    WorkCard {
                                        VStack(alignment:.leading,spacing:12) {
                                            CameraIllustration(camera:camera).scaleEffect(0.85).frame(height:230)
                                            HStack {Text(camera.name).font(.title2.bold());Spacer();if store.state.cameraID == camera.id {Image(systemName:"checkmark.circle.fill").foregroundStyle(LabColor.brass)}}
                                            Text(camera.subtitle).foregroundStyle(LabColor.muted)
                                            Text("\(camera.frames)张 · \(camera.separateCock ? "独立上弦" : "过片联动上弦")")
                                                .font(.subheadline).foregroundStyle(LabColor.brass)
                                        }
                                    }
                                }.buttonStyle(.plain).accessibilityIdentifier("camera-\(camera.id)")
                            }
                        }
                    } else {
                        ScrollView(.horizontal,showsIndicators:false){HStack(spacing:10){
                            Button("全部"){process=nil}.buttonStyle(LabButton(secondary:process != nil))
                            ForEach(FilmProcess.allCases,id:\.self){value in Button(value.rawValue){process=value}.buttonStyle(LabButton(secondary:process != value))}
                        }}
                        LazyVGrid(columns:Array(repeating:GridItem(.flexible(minimum:0),spacing:18),count:geometry.size.width > 1050 ? 3 : geometry.size.width > 650 ? 2 : 1),spacing:18) {
                            ForEach(FilmStock.all.filter{process == nil || $0.process == process}){stock in
                                Button {store.selectFilm(stock.id)} label:{
                                    WorkCard {
                                        VStack(alignment:.leading,spacing:18) {
                                            HStack {FilmCanister(stock:stock);Spacer();if store.state.filmID == stock.id {Image(systemName:"checkmark.circle.fill").foregroundStyle(LabColor.brass)}}
                                            Text(stock.name).font(.system(.title3,design:.monospaced,weight:.bold))
                                            Text("ISO \(stock.iso) · \(stock.process.rawValue) · \(stock.family)").font(.subheadline).foregroundStyle(LabColor.brass)
                                            Text(stock.description).foregroundStyle(LabColor.muted)
                                        }
                                    }
                                }.buttonStyle(.plain).accessibilityIdentifier("film-\(stock.id)")
                            }
                        }
                    }
                    WorkCard {
                        VStack(alignment:.leading,spacing:16) {
                            Text("下一卷：\(CameraModel.get(store.state.cameraID).name) + \(FilmStock.get(store.state.filmID).name)").font(.headline)
                            Text("选好的组合只用于新胶卷，不会修改已经拍下的照片。所有胶片均提供数字135与120配置。")
                                .font(.subheadline).foregroundStyle(LabColor.muted)
                            Button("回到相机装卷",action:startRoll).buttonStyle(LabButton())
                        }
                    }
                }.padding(26).frame(maxWidth:1400).frame(maxWidth:.infinity)
            }
        }
    }
}
struct RollCabinet: View {
    @EnvironmentObject private var store: StudioStore
    var open: (RollStage) -> Void
    var body: some View {
        ScrollView {
            VStack(alignment:.leading,spacing:22) {
                Text("EVERY ROLL TELLS A STORY.").font(.system(.caption,design:.monospaced)).tracking(3).foregroundStyle(LabColor.brass)
                Text("胶卷柜").font(.system(.largeTitle,design:.serif,weight:.medium))
                if store.state.rolls.isEmpty {
                    EmptyWorkbench(title:"第一卷还在等你",text:"到器材架挑选机身与胶片，再回相机工作台装卷。",icon:"square.stack.3d.up")
                }
                ForEach(store.state.rolls.reversed()){roll in
                    Button {store.selectRoll(roll.id);open(roll.stage)} label:{
                        WorkCard {
                            HStack(alignment:.top,spacing:22) {
                                FilmCanister(stock:roll.stock)
                                VStack(alignment:.leading,spacing:10) {
                                    Text(roll.stock.name).font(.title2.bold())
                                    Text(roll.camera.name+" · "+roll.camera.subtitle).foregroundStyle(LabColor.muted)
                                    Text("\(roll.frames.count)/\(roll.capacity) 张 · \(roll.stage.title)").foregroundStyle(LabColor.brass)
                                    Text("已扫描 \(roll.frames.filter{$0.scan != nil}.count) 张").font(.subheadline).foregroundStyle(LabColor.muted)
                                    Text(roll.created.formatted(date:.abbreviated,time:.shortened)).font(.caption).foregroundStyle(LabColor.muted)
                                }.frame(maxWidth:.infinity,alignment:.leading)
                            }
                        }
                    }.buttonStyle(.plain)
                }
            }.padding(26).frame(maxWidth:1100).frame(maxWidth:.infinity)
        }
    }
}
