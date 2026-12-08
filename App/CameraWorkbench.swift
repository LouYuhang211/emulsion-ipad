import SwiftUI
import PhotosUI

struct CameraWorkbench: View {
    @EnvironmentObject private var store: StudioStore
    var openGear: () -> Void
    @State private var cameraPresented = false
    @State private var picked: PhotosPickerItem?
    @State private var rewindConfirm = false
    var camera: CameraModel {store.roll?.stage.cameraLoaded == true ? store.roll!.camera : .get(store.state.cameraID)}
    var body: some View {
        GeometryReader { geometry in
            ScrollView {
                VStack(alignment:.leading,spacing:24) {
                    HStack(alignment:.top) {
                        VStack(alignment:.leading,spacing:9) {
                            Text("THE CAMERA ROOM").font(.system(.caption,design:.monospaced)).tracking(3).foregroundStyle(LabColor.brass)
                            Text(camera.name).font(.system(.largeTitle,design:.serif,weight:.medium))
                            Text(camera.subtitle).foregroundStyle(LabColor.muted)
                        }
                        Spacer()
                        Button(action:openGear){Label("切换器材",systemImage:"camera.aperture")}.buttonStyle(LabButton(secondary:true))
                    }
                    if geometry.size.width > 920 {
                        HStack(alignment:.top,spacing:22) {cameraBody;operations.frame(width:345)}
                    } else {cameraBody;operations}
                    if let roll = store.roll, roll.stage.cameraLoaded {exposureControls(roll)}
                }.padding(26).frame(maxWidth:1400).frame(maxWidth:.infinity)
            }
        }
        .onAppear {
            if let loaded = store.state.loadedRoll, store.roll?.id != loaded.id { store.selectRoll(loaded.id) }
        }
        .fullScreenCover(isPresented:$cameraPresented) {
            SystemCamera(captured:{image in
                cameraPresented = false
                Task {await store.capture(image:image,source:"系统相机")}
            },cancelled:{cameraPresented = false}).ignoresSafeArea()
        }
        .onChange(of:picked) {_,item in
            guard let item else {return}
            Task {
                do {
                    guard let data = try await item.loadTransferable(type:Data.self) else {throw FilmError.message("照片读取取消。")}
                    let image = try await Task.detached {try FilmImaging.decode(data)}.value
                    await store.capture(image:image,source:"选择的照片")
                } catch {store.error = error.localizedDescription}
                picked = nil
            }
        }
        .confirmationDialog("提前收卷？",isPresented:$rewindConfirm,titleVisibility:.visible) {
            Button("确认提前收卷"){store.rewind()}.accessibilityIdentifier("confirmRewind")
            Button("继续拍摄",role:.cancel){}
        } message:{Text("已拍照片会保留；这卷未曝光的剩余张数将放弃。")}
    }
    private var cameraBody: some View {
        WorkCard {
            VStack(spacing:18) {
                CameraIllustration(camera:camera,loaded:store.roll?.stage != .openBack,
                    backOpen:store.roll.map{[.insert,.leader,.engage,.closeBack,.remove].contains($0.stage)} ?? false)
                HStack {
                    Text(store.roll?.stage.cameraLoaded == true ? store.roll!.stock.name : "NO FILM LOADED")
                        .font(.system(.subheadline,design:.monospaced,weight:.bold)).foregroundStyle(LabColor.brass)
                    Spacer()
                    Text(store.roll.flatMap{$0.stage.cameraLoaded ? String(format:"%02d / %02d",$0.frames.count,$0.capacity) : nil} ?? "— / —")
                        .font(.system(.title2,design:.monospaced,weight:.medium))
                }
                if let roll = store.roll, roll.stage.cameraLoaded {
                    HStack {
                        Label(roll.stage == .ready ? "快门已就绪" : roll.stage.title,systemImage:roll.stage == .ready ? "circle.inset.filled" : "circle.dashed")
                        Spacer()
                        Text(roll.camera.format.rawValue)
                    }.font(.subheadline).foregroundStyle(LabColor.muted)
                    Rectangle().fill(.black).frame(height:92).overlay {
                        HStack(spacing:10) {
                            ForEach(0..<6,id:\.self){i in
                                RoundedRectangle(cornerRadius:4).fill(Color(red:0.27,green:0.15,blue:0.09))
                                    .overlay(Text(i < min(6,roll.frames.count) ? "\(max(1,roll.frames.count-5)+i)" : "·").font(.caption.monospaced()).foregroundStyle(LabColor.brass))
                            }
                        }.padding(12)
                    }.clipShape(RoundedRectangle(cornerRadius:12))
                    Text("潜影不会即时预览。收卷、冲洗与扫描之后再揭晓。").font(.subheadline).foregroundStyle(LabColor.muted)
                } else {
                    Text("一卷胶片，一段慢下来的时间。\n选好机身与胶片，从打开后盖开始。")
                        .foregroundStyle(LabColor.muted).multilineTextAlignment(.center).lineSpacing(7)
                }
            }
        }
    }
    @ViewBuilder private var operations: some View {
        WorkCard {
            VStack(alignment:.leading,spacing:20) {
                if let roll = store.roll, roll.stage.cameraLoaded {
                    Text(roll.stage.title).font(.title2.bold()).accessibilityIdentifier("stepTitle")
                    Text(cameraInstruction(roll)).foregroundStyle(LabColor.muted).lineSpacing(6)
                    if roll.stage == .ready {
                        Button {
                            Task {do {try await CameraPermission.request();cameraPresented = true} catch {store.error = error.localizedDescription}}
                        } label:{Label("按下快门",systemImage:"camera.fill").frame(maxWidth:.infinity)}
                            .buttonStyle(LabButton()).disabled(store.busy).accessibilityIdentifier("systemShutter")
                        PhotosPicker(selection:$picked,matching:.images,photoLibrary:.shared()) {
                            Label("从照片曝光",systemImage:"photo").frame(maxWidth:.infinity)
                        }.buttonStyle(LabButton(secondary:true)).disabled(store.busy)
                        Button {
                            Task {await store.capture(image:FilmImaging.practiceImage(),source:"原创练习图")}
                        } label:{Label("练习场景曝光",systemImage:"mountain.2").frame(maxWidth:.infinity)}
                            .buttonStyle(LabButton(secondary:true)).disabled(store.busy).accessibilityIdentifier("practiceCapture")
                        Text("拍摄将全屏打开系统相机；取消不消耗胶片。")
                            .font(.caption).foregroundStyle(LabColor.muted)
                    } else if roll.stage == .rewind {
                        WheelControl(title:roll.camera.rewindLabel,count:roll.turns,total:5,identifier:"rewindWheel"){store.act(.turnRewind)}
                    } else if let action = cameraAction(roll) {
                        Button {store.act(action.0)} label:{Label(action.1,systemImage:action.2).frame(maxWidth:.infinity)}
                            .buttonStyle(LabButton()).disabled(store.busy).accessibilityIdentifier("primaryAction")
                    }
                    if roll.stage.canRewind && !roll.frames.isEmpty {
                        Button(roll.full ? "胶卷已满，开始收卷" : "开始收卷") {
                            if roll.full {store.rewind()} else {rewindConfirm = true}
                        }.buttonStyle(LabButton(secondary:true)).accessibilityIdentifier("startRewind")
                    }
                    if store.busy {ProgressView("正在记录曝光…").tint(LabColor.brass)}
                } else {
                    Text("开始新的一卷").font(.title2.bold())
                    Text("\(CameraModel.get(store.state.cameraID).name)\n\(FilmStock.get(store.state.filmID).name)")
                        .font(.system(.body,design:.monospaced)).lineSpacing(9).foregroundStyle(LabColor.brass)
                    Toggle("6张练习卷",isOn:Binding(get:{store.state.practiceRoll},set:{store.setPractice($0)}))
                    Text(store.state.practiceRoll ? "缩短一卷的拍摄数量，仍需亲手完成全部步骤。" : "标准画幅张数：\(camera.frames) 张。")
                        .font(.subheadline).foregroundStyle(LabColor.muted)
                    Button {store.newRoll()} label:{Label("拿起新胶卷",systemImage:"plus.circle").frame(maxWidth:.infinity)}
                        .buttonStyle(LabButton()).accessibilityIdentifier("newRoll")
                }
            }
        }
    }
    private func exposureControls(_ roll: FilmRoll) -> some View {
        WorkCard {
            VStack(alignment:.leading,spacing:18) {
                HStack {
                    Label("曝光控制台",systemImage:"dial.medium").font(.headline)
                    Spacer()
                    Text(String(format:"模拟测光 %+.1f EV",roll.exposure.meter)).font(.system(.subheadline,design:.monospaced))
                        .foregroundStyle(abs(roll.exposure.meter)<0.6 ? .mint : LabColor.brass)
                }
                ViewThatFits(in:.horizontal) {
                    HStack(spacing:24){dials(roll)}
                    VStack(alignment:.leading,spacing:16){dials(roll)}
                }
                HStack {
                    Text("模拟对焦").font(.subheadline)
                    Slider(value:Binding(get:{roll.exposure.focus},set:{value in var e = roll.exposure;e.focus=value;store.setExposure(e)}),in:0...1)
                    Text(roll.exposure.focus > 0.8 ? "清晰" : "柔焦").font(.subheadline).frame(width:45)
                }
                Text("这些参数控制数字胶片效果，系统相机负责真实拍摄。测光场景由你选择。")
                    .font(.caption).foregroundStyle(LabColor.muted)
            }
        }.disabled(store.busy)
    }
    @ViewBuilder private func dials(_ roll: FilmRoll) -> some View {
        Picker("光圈",selection:Binding(get:{roll.exposure.aperture},set:{v in var e=roll.exposure;e.aperture=v;store.setExposure(e)})) {
            ForEach(Exposure.apertures,id:\.self){Text("f/\($0.formatted())").tag($0)}
        }.pickerStyle(.menu)
        Picker("快门",selection:Binding(get:{roll.exposure.shutter},set:{v in var e=roll.exposure;e.shutter=v;store.setExposure(e)})) {
            ForEach(Exposure.shutters,id:\.self){v in Text(v >= 1 ? "1s" : "1/\(Int((1/v).rounded()))").tag(v)}
        }.pickerStyle(.menu)
        Picker("ISO",selection:Binding(get:{roll.exposure.isoDial},set:{v in var e=roll.exposure;e.isoDial=v;store.setExposure(e)})) {
            ForEach([50,80,100,160,200,400,800,1600,3200],id:\.self){Text("\($0)").tag($0)}
        }.pickerStyle(.menu)
        Picker("场景",selection:Binding(get:{roll.exposure.sceneEV},set:{v in var e=roll.exposure;e.sceneEV=v;store.setExposure(e)})) {
            Text("晴天 EV15").tag(15.0);Text("阴天 EV13").tag(13.0);Text("室内 EV8").tag(8.0);Text("夜景 EV5").tag(5.0)
        }.pickerStyle(.menu)
    }
    private func cameraInstruction(_ roll: FilmRoll) -> String {
        switch roll.stage {
        case .openBack:return "先解开后盖锁扣。装卷从这里开始。"
        case .insert:return roll.camera.format == .medium ? "把120胶卷放入供片仓，保留背纸。" : "把135暗盒放入供片仓。"
        case .leader:return roll.camera.format == .medium ? "拉出背纸，连接收片轴。" : "轻轻拉出片头，横跨曝光窗口。"
        case .engage:return "把片头固定到收片轴，让输片结构接住胶片。"
        case .closeBack:return "检查片头固定，再合上后盖。"
        case .iso:return "当前胶片 ISO \(roll.stock.iso)。在下方控制台设置ISO，然后确认。"
        case .advance:return "推进到第一张位置。独立上弦机型还需要再给快门上弦。"
        case .cock:return "这台相机将过片与快门上弦分开，请完成第二个动作。"
        case .ready:return "调节模拟曝光参数，再打开系统相机构图拍摄；也可用照片或原创练习图体验。"
        case .exposed:return roll.full ? "这一卷已拍满，解除锁定并开始收卷。" : "先过片再拍下一张，不会自动连拍。"
        case .release:return roll.camera.format == .medium ? "将胶片与背纸继续卷到收片轴，不会倒回供片轴。" : "按下回卷释放按钮，让胶片离开过片机构。"
        case .rewind:return roll.camera.format == .medium ? "转动收片轴直到背纸全部卷好。" : "转动旋钮，把胶片收回暗盒后才能开盖。"
        case .reopen:return "胶片已经收好，现在可以安全打开后盖。"
        case .remove:return roll.camera.format == .medium ? "取出收片轴上的胶卷，粘好背纸封条。" : "取出胶卷暗盒，带进数字暗房。"
        default:return "跟随当前步骤继续。"
        }
    }
    private func cameraAction(_ roll: FilmRoll) -> (RollAction,String,String)? {
        switch roll.stage {
        case .openBack:return(.open,"打开后盖","lock.open")
        case .insert:return(.insert,"装入胶卷","shippingbox")
        case .leader:return(.pullLeader,"拉出片头","hand.draw")
        case .engage:return(.engage,"固定到收片轴","link")
        case .closeBack:return(.close,"合上后盖","lock")
        case .iso:return(.setISO,"确认感光度","dial.medium")
        case .advance:return(.advance,roll.camera.advanceLabel,"arrow.clockwise")
        case .exposed: return roll.full ? nil : (.advance,roll.camera.advanceLabel,"arrow.clockwise")
        case .cock:return(.cock,"压下快门上弦杆","bolt")
        case .release:return(.release,"按下收卷解锁","lock.open")
        case .reopen:return(.reopen,"打开后盖取卷","lock.open")
        case .remove:return(.remove,"取出并收好胶卷","shippingbox")
        default:return nil
        }
    }
}
