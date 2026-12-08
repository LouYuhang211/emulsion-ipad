import SwiftUI

private struct SharedScan: Identifiable {var url:URL;var id:String{url.path}}
struct ScannerWorkbench: View {
    @EnvironmentObject private var store: StudioStore
    @State private var selected: UUID?
    @State private var exposure = 0.0
    @State private var warmth = 0.0
    @State private var sharing: SharedScan?
    var frame: FilmFrame? {store.roll?.frames.first(where:{$0.id == selected}) ?? store.roll?.frames.first}
    var body: some View {
        GeometryReader {geometry in
            ScrollView {
                VStack(alignment:.leading,spacing:24) {
                    HStack {
                        VStack(alignment:.leading,spacing:8) {
                            Text("THE SCANNING TABLE").font(.system(.caption,design:.monospaced)).tracking(3).foregroundStyle(LabColor.brass)
                            Text("把这一刻，带回光里。").font(.system(.title,design:.serif,weight:.medium))
                        };Spacer()
                    }
                    if let roll = store.roll, [.align,.scan,.complete].contains(roll.stage), let frame {
                        if geometry.size.width > 920 {
                            HStack(alignment:.top,spacing:22){preview(roll,frame);controls(roll,frame).frame(width:330)}
                        } else {preview(roll,frame);controls(roll,frame)}
                        Text("接触印样 / \(roll.frames.filter{$0.scan != nil}.count) 张已扫描").font(.headline)
                        ScrollView(.horizontal,showsIndicators:false) {
                            HStack(spacing:15) {
                                ForEach(roll.frames){item in
                                    Button {selected=item.id;exposure=0;warmth=0} label:{
                                        VStack(spacing:8) {
                                            PhotoTile(file:item.scan ?? item.original,negative:item.scan == nil && roll.stock.process != .slide)
                                                .frame(width:120,height:100).background(.black)
                                                .clipShape(RoundedRectangle(cornerRadius:7))
                                                .overlay(RoundedRectangle(cornerRadius:7).stroke(frame.id == item.id ? LabColor.brass : .clear,lineWidth:2))
                                            Text(String(format:"%02d",item.number)+(item.scan == nil ? " · 底片" : " · 成片")).font(.system(.caption,design:.monospaced))
                                        }
                                    }.buttonStyle(.plain).disabled(store.busy)
                                }
                            }.padding(.vertical,5)
                        }
                    } else {EmptyWorkbench(title:"扫描台等待一卷干燥胶片",text:"请先完成装卷、拍摄、取卷和数字冲洗。这里会在胶片晾干后开启。",icon:"scanner")}
                }.padding(26).frame(maxWidth:1400).frame(maxWidth:.infinity)
            }
        }.sheet(item:$sharing){ShareSheet(url:$0.url)}
            .onChange(of:store.roll?.id){_,_ in selected=nil;exposure=0;warmth=0}
    }
    private func preview(_ roll: FilmRoll,_ frame: FilmFrame) -> some View {
        WorkCard {
            VStack(alignment:.leading,spacing:16) {
                HStack {Text(roll.stock.name).font(.system(.headline,design:.monospaced));Spacer();Text("FRAME \(frame.number)").font(.system(.subheadline,design:.monospaced)).foregroundStyle(LabColor.brass)}
                ZStack {
                    RoundedRectangle(cornerRadius:12).fill(.black)
                    PhotoTile(file:frame.scan ?? frame.original,negative:frame.scan == nil && roll.stock.process != .slide)
                        .id((frame.scan ?? frame.original)+String(frame.wipes))
                        .padding(18)
                    if frame.scan == nil && frame.wipes < 3 {
                        ForEach(0..<5){index in
                            Circle().fill(.white.opacity(0.65)).frame(width:3,height:3)
                                .offset(x:CGFloat(index-2)*41,y:CGFloat(index%3-1)*52)
                        }
                    }
                    if store.busy {Rectangle().fill(.black.opacity(0.5));ProgressView("正在扫描与成像…").tint(LabColor.brass)}
                }.frame(height:370).contentShape(Rectangle())
                    .gesture(DragGesture(minimumDistance:30).onEnded{_ in store.wipe(frame.id)})
                Text(frame.scan == nil ? (roll.stock.process == .slide ? "反转片模拟预览 · 还没有扫描文件" : "负片模拟预览 · 扫描后揭晓成片") : "扫描成片 · \(frame.source)")
                    .font(.subheadline).foregroundStyle(LabColor.muted)
                Text("f/\(frame.exposure.aperture.formatted()) · \(frame.exposure.shutterLabel) · ISO \(roll.stock.iso) · \(roll.camera.name)")
                    .font(.system(.caption,design:.monospaced)).foregroundStyle(LabColor.brass)
            }
        }
    }
    private func controls(_ roll: FilmRoll,_ frame: FilmFrame) -> some View {
        WorkCard {
            VStack(alignment:.leading,spacing:20) {
                Text(roll.stage == .align ? "装入扫描片夹" : "第 \(frame.number) 张扫描").font(.title2.bold()).accessibilityIdentifier("stepTitle")
                if roll.stage == .align {
                    Text("把干燥底片放入片夹，沿画幅边缘对齐。原片会一直保留。")
                        .foregroundStyle(LabColor.muted)
                    Button {store.act(.align)} label:{Label("对齐并锁好片夹",systemImage:"viewfinder").frame(maxWidth:.infinity)}
                        .buttonStyle(LabButton()).accessibilityIdentifier("primaryAction")
                } else {
                    Text("擦拭底片 \(frame.wipes)/3").font(.headline).foregroundStyle(LabColor.brass)
                    Text("在预览上滑动擦拭，或点按除尘。")
                        .font(.subheadline).foregroundStyle(LabColor.muted)
                    Button {store.wipe(frame.id)} label:{Label("除尘一次",systemImage:"sparkles").frame(maxWidth:.infinity)}
                        .buttonStyle(LabButton(secondary:true)).disabled(store.busy).accessibilityIdentifier("wipe")
                    VStack(alignment:.leading,spacing:8) {
                        Text(String(format:"扫描曝光 %+.1f EV",exposure)).font(.subheadline)
                        Slider(value:$exposure,in:-2...2,step:0.1).accessibilityLabel("扫描曝光")
                        Text("扫描色温").font(.subheadline)
                        Slider(value:$warmth,in:-1...1,step:0.1).accessibilityLabel("扫描色温")
                    }.disabled(store.busy)
                    Button {Task{await store.scan(frame.id,exposure:exposure,warmth:warmth)}} label:{
                        Label(frame.scan == nil ? "开始扫描" : "重新扫描",systemImage:"scanner").frame(maxWidth:.infinity)
                    }.buttonStyle(LabButton()).disabled(frame.wipes<3 || store.busy).accessibilityIdentifier("scan")
                    if let file = frame.scan {
                        Label("成片已保存到本机",systemImage:"checkmark.circle.fill").font(.subheadline).foregroundStyle(.mint).accessibilityIdentifier("scanSaved")
                        Button {sharing=SharedScan(url:StudioDisk.url(file))} label:{Label("分享 / 导出到文件",systemImage:"square.and.arrow.up").frame(maxWidth:.infinity)}
                            .buttonStyle(LabButton(secondary:true)).disabled(store.busy).accessibilityIdentifier("shareScan")
                        Button {
                            Task{do {try await PhotoExport.save(StudioDisk.url(file));store.notice="成片已添加到系统照片。"} catch {store.error=error.localizedDescription}}
                        } label:{Label("保存到系统照片",systemImage:"photo.badge.plus").frame(maxWidth:.infinity)}
                            .buttonStyle(LabButton(secondary:true)).disabled(store.busy)
                    }
                }
            }
        }
    }
}
