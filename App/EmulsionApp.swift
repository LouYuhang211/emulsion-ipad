import SwiftUI

@main struct EmulsionApp: App {
    @StateObject private var store = StudioStore()
    var body: some Scene {
        WindowGroup { StudioRoot().environmentObject(store).preferredColorScheme(.dark).tint(LabColor.brass) }
    }
}
enum StudioPage: String, CaseIterable, Identifiable {
    case camera = "相机", darkroom = "暗房", scanner = "扫描台", rolls = "胶卷柜", gear = "器材架"
    var id: String {rawValue}
    var icon: String {
        switch self {case .camera:return "camera";case .darkroom:return "drop";case .scanner:return "scanner";case .rolls:return "square.stack.3d.up";case .gear:return "camera.aperture"}
    }
}
struct StudioRoot: View {
    @EnvironmentObject private var store: StudioStore
    @State private var page: StudioPage? = .camera
    @State private var guide = false
    var body: some View {
        NavigationSplitView {
            VStack(alignment:.leading,spacing:0) {
                VStack(alignment:.leading,spacing:7) {
                    HStack(spacing:8) {
                        Circle().fill(LabColor.orange).frame(width:8,height:8)
                        Text("EMULSION").font(.system(.title3,design:.monospaced,weight:.bold)).tracking(3)
                    }
                    Text("片场 / 手作影像实验室").font(.subheadline).foregroundStyle(LabColor.muted)
                }.padding(24).padding(.top,10)
                List(StudioPage.allCases,selection:$page) { item in
                    NavigationLink(value:item) { Label(item.rawValue,systemImage:item.icon).padding(.vertical,12) }
                }.listStyle(.sidebar).scrollContentBackground(.hidden)
                VStack(alignment:.leading,spacing:12) {
                    Text("SLOW DOWN.\nMAKE A FRAME.").font(.system(.caption,design:.monospaced,weight:.medium)).tracking(2).lineSpacing(7)
                    Text("装卷 · 曝光 · 冲洗 · 扫描").font(.caption).foregroundStyle(LabColor.muted)
                }.padding(24)
            }.background(LabColor.background).navigationTitle("片场").toolbar(.hidden,for:.navigationBar)
                .navigationSplitViewColumnWidth(min:200,ideal:230,max:260)
        } detail: {
            NavigationStack {
                Group {
                    switch page ?? .camera {
                    case .camera: CameraWorkbench(openGear:{page = .gear})
                    case .darkroom: DarkroomWorkbench()
                    case .scanner: ScannerWorkbench()
                    case .gear: GearShelf(startRoll:{page = .camera})
                    case .rolls: RollCabinet(open:{stage in page = stage.darkroom ? .darkroom : [.align,.scan,.complete].contains(stage) ? .scanner : .camera})
                    }
                }.background(LabColor.background)
                    .navigationTitle((page ?? .camera).rawValue).navigationBarTitleDisplayMode(.inline)
                    .toolbar {
                        ToolbarItem(placement:.topBarTrailing) {
                            Button {guide = true} label:{Label("流程手册",systemImage:"book.closed")}
                        }
                    }
            }
        }.foregroundStyle(LabColor.cream).navigationSplitViewStyle(.balanced)
            .sheet(isPresented:$guide) { FlowManual() }
            .onChange(of:store.roll?.stage) {_,stage in
                if stage == .bag {page = .darkroom}
                if stage == .align {page = .scanner}
            }
            .alert("请核对",isPresented:Binding(get:{store.error != nil},set:{if !$0 {store.error = nil}})) {
                Button("知道了",role:.cancel) {store.error = nil}
            } message:{Text(store.error ?? "")}
            .overlay(alignment:.bottom) {
                if let notice = store.notice {
                    HStack {
                        Text(notice).font(.subheadline)
                        Button {store.notice = nil} label:{Image(systemName:"xmark.circle.fill").frame(width:44,height:44)}.accessibilityLabel("关闭提示")
                    }.padding(.horizontal,18).background(.regularMaterial,in:RoundedRectangle(cornerRadius:18)).padding(20)
                        .task(id:notice) {try? await Task.sleep(for:.seconds(6));if store.notice == notice {store.notice = nil}}
                }
            }
    }
}
struct FlowManual: View {
    @Environment(\.dismiss) private var dismiss
    var body: some View {
        NavigationStack {
            List {
                Section("完整的胶片体验") {
                    Text("每一步都由你来完成。换机、换胶片影响画幅、张数、操作和成像；已装卷的相机与胶片固定到这一卷，收卷取出后可以切换。")
                    ForEach(["开盖、装卷、牵引片头、咬合、关盖、设置ISO","过片、上弦、测光与对焦、系统相机曝光","解除锁定、收卷、开盖、取卷","暗袋、开卷、裁片头、盘片、装罐、封罐","调温、选药液、注入、搅动、计时、放液","晾干、装片夹、除尘、调扫描参数、扫描与导出"],id:\.self) {Text($0)}
                }
                Section("两种影像世界") {
                    Text("系统相机负责实际取景与拍照；工作台上的光圈、快门、测光和对焦用于数字胶片成像模拟，不会改变系统相机的硬件设置。场景亮度由你选择，不是自动实测测光。")
                    Text("18种胶片与8款相机均为原创模拟配置，不宣称精确复刻真实品牌。相机画幅为数字裁切，系统设备不会因此获得真实中画幅传感器。")
                }
                Section("数字暗房") {
                    Text("黑白、C-41和E-6分别使用不同的药浴顺序。这里的时间已压缩，温度为模拟交互目标，不是实际冲洗配方或操作指导。胶卷在显影罐封好前保持避光，不把暗房红灯当作胶片安全照明。")
                }
                Section("照片属于你") {
                    Text("原片、冲洗进度与扫描保存在 iPad 本机；无需账号或网络，不上传照片。每次只导入你选择的照片，保存到系统照片时才请求添加权限。请将重要成片主动导出，卸载应用会移除本机档案。")
                }
            }.navigationTitle("流程手册").toolbar {ToolbarItem(placement:.confirmationAction){Button("完成"){dismiss()}}}
        }.preferredColorScheme(.dark)
    }
}
