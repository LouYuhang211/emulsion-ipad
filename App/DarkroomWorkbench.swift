import SwiftUI

struct DarkroomWorkbench: View {
    @EnvironmentObject private var store: StudioStore
    @State private var chosenBottle: Int?
    var body: some View {
        GeometryReader {geometry in
            ScrollView {
                VStack(alignment:.leading,spacing:24) {
                    HStack {
                        VStack(alignment:.leading,spacing:8) {
                            Text("THE DARKROOM").font(.system(.caption,design:.monospaced)).tracking(3).foregroundStyle(LabColor.orange)
                            Text("让潜影慢慢浮现。").font(.system(.title,design:.serif,weight:.medium))
                        }
                        Spacer()
                        Image(systemName:"lightbulb.slash").foregroundStyle(LabColor.orange).font(.title2)
                    }
                    if let roll = store.roll, roll.stage.darkroom {
                        if geometry.size.width > 850 {
                            HStack(alignment:.top,spacing:22) {tank(roll);controls(roll).frame(width:350)}
                        } else {tank(roll);controls(roll)}
                        WorkCard {
                            VStack(alignment:.leading,spacing:14) {
                                HStack {Text(roll.stock.process.rawValue+" 冲洗路线").font(.headline);Spacer();Text("数字模拟 · 时间压缩").font(.caption).foregroundStyle(LabColor.orange)}
                                ForEach(Array(roll.stock.process.baths.enumerated()),id:\.offset){index,bath in
                                    HStack {
                                        Image(systemName:index < roll.bathIndex ? "checkmark.circle.fill" : index == roll.bathIndex ? "circle.inset.filled" : "circle")
                                            .foregroundStyle(index <= roll.bathIndex ? LabColor.orange : LabColor.muted)
                                        Text(bath.name)
                                        Spacer()
                                        Text(bath.explanation).font(.subheadline).foregroundStyle(LabColor.muted)
                                    }
                                }
                            }
                        }
                    } else {
                        EmptyWorkbench(title:store.roll == nil ? "暗房还没有胶卷" : "先完成收卷与取卷",text:"从相机取出胶卷后，暗袋、装罐与冲洗工作台会准备好。",icon:"drop")
                    }
                }.padding(26).frame(maxWidth:1300).frame(maxWidth:.infinity)
            }
        }.onChange(of:store.roll?.bathIndex){_,_ in chosenBottle=nil}
    }
    private func tank(_ roll: FilmRoll) -> some View {
        WorkCard {
            VStack(spacing:20) {
                HStack {Text(roll.stock.name).font(.system(.headline,design:.monospaced));Spacer();Text(roll.stock.process.rawValue).foregroundStyle(LabColor.orange)}
                ZStack {
                    RadialGradient(colors:[LabColor.orange.opacity(0.12),.clear],center:.center,startRadius:10,endRadius:220)
                    if [.bag,.openCanister,.trim,.spool].contains(roll.stage) {
                        RoundedRectangle(cornerRadius:35).fill(.black).frame(width:260,height:225)
                            .overlay(RoundedRectangle(cornerRadius:35).stroke(Color(white:0.25),lineWidth:3))
                        VStack(spacing:20) {
                            Image(systemName:roll.stage == .spool ? "circle.dotted.circle" : "hand.raised.fingers.spread")
                                .font(.system(size:65,weight:.ultraLight)).foregroundStyle(LabColor.muted)
                            Text("CHANGING BAG").font(.system(.caption,design:.monospaced)).tracking(3).foregroundStyle(LabColor.muted)
                        }
                    } else if [.hang,.dry].contains(roll.stage) {
                        VStack(spacing:0) {
                            Rectangle().fill(LabColor.brass).frame(width:150,height:5)
                            ForEach(0..<3){i in
                                RoundedRectangle(cornerRadius:3).fill(Color(red:0.37,green:0.20,blue:0.10)).frame(width:110,height:65)
                                    .overlay(Text("\(i+1)").foregroundStyle(LabColor.brass).font(.caption))
                                    .padding(.vertical,6)
                            }
                            Image(systemName:"drop").foregroundStyle(LabColor.orange.opacity(0.6))
                        }
                    } else {
                        VStack(spacing:0) {
                            RoundedRectangle(cornerRadius:12).fill(LabColor.orange.gradient).frame(width:200,height:35)
                            ZStack(alignment:.bottom) {
                                RoundedRectangle(cornerRadius:22).fill(LinearGradient(colors:[Color(white:0.28),.black],startPoint:.leading,endPoint:.trailing))
                                if roll.stage == .bath && roll.bathPhase != .pour {
                                    RoundedRectangle(cornerRadius:18).fill(LabColor.orange.opacity(0.18)).frame(height:roll.bathPhase == .drain ? 48 : 180)
                                }
                                VStack(spacing:15) {
                                    Image(systemName:"circle.dotted.circle").font(.system(size:64,weight:.ultraLight)).rotationEffect(.degrees(Double(roll.inversions)*35))
                                    Text("EMULSION\nDEVELOPING TANK").font(.system(.caption,design:.monospaced)).tracking(2).multilineTextAlignment(.center)
                                }.frame(maxWidth:.infinity,maxHeight:.infinity)
                            }.frame(width:220,height:240)
                        }.rotationEffect(.degrees(roll.stage == .bath && roll.bathPhase == .agitate ? Double(roll.inversions%2)*9-4 : 0))
                            .animation(.easeInOut(duration:0.3),value:roll.inversions)
                    }
                }.frame(height:325)
                Text(roll.stage.title).font(.title3.bold()).accessibilityIdentifier("stepTitle")
                Text([.bag,.openCanister,.trim,.spool,.tank,.seal].contains(roll.stage) ? "全黑暗袋中操作。封罐前胶片保持避光。" : "每次加液、搅动和放液，都由你来完成。")
                    .font(.subheadline).foregroundStyle(LabColor.muted).multilineTextAlignment(.center)
            }
        }
    }
    @ViewBuilder private func controls(_ roll: FilmRoll) -> some View {
        WorkCard {
            VStack(alignment:.leading,spacing:20) {
                if roll.stage == .spool {
                    WheelControl(title:"转动片芯盘片",count:roll.turns,total:4,identifier:"spoolWheel"){store.act(.turnSpool)}
                } else if roll.stage == .temperature {
                    Text("准备 \(roll.stock.process.rawValue) 药浴").font(.title2.bold())
                    Text("数字水浴目标 \(Int(roll.stock.process.temperature))°C").foregroundStyle(LabColor.muted)
                    Text("\(Int(roll.temperature))°C").font(.system(size:48,weight:.light,design:.monospaced)).foregroundStyle(LabColor.orange)
                    Slider(value:Binding(get:{roll.temperature},set:{store.setTemperature($0)}),in:18...40,step:1)
                        .accessibilityLabel("水浴温度").accessibilityIdentifier("temperatureSlider")
                    HStack {
                        Button {store.setTemperature(max(18,roll.temperature-1))} label:{Label("降1°C",systemImage:"minus")}
                            .buttonStyle(LabButton(secondary:true)).disabled(roll.temperature<=18).accessibilityIdentifier("temperatureDown")
                        Spacer()
                        Button {store.setTemperature(min(40,roll.temperature+1))} label:{Label("升1°C",systemImage:"plus")}
                            .buttonStyle(LabButton(secondary:true)).disabled(roll.temperature>=40).accessibilityIdentifier("temperatureUp")
                    }
                    Picker("迫冲风格",selection:Binding(get:{roll.push},set:{store.setPush($0)})) {
                        Text("标准").tag(0);Text("+1档").tag(1);Text("+2档").tag(2)
                    }.pickerStyle(.segmented)
                    Text("迫冲风格影响数字反差与颗粒，不替代实际冲洗时间配方。")
                        .font(.caption).foregroundStyle(LabColor.muted)
                    primary("确认水浴温度",.setTemperature).disabled(abs(roll.temperature-roll.stock.process.temperature)>0.5)
                } else if roll.stage == .bath, let bath = roll.bath {
                    Text("\(roll.bathIndex+1) / \(roll.stock.process.baths.count)").font(.system(.subheadline,design:.monospaced)).foregroundStyle(LabColor.orange)
                    Text(bath.name).font(.title.bold())
                    Text(bath.explanation).foregroundStyle(LabColor.muted)
                    switch roll.bathPhase {
                    case .pour:
                        Button {chosenBottle=roll.bathIndex} label:{
                            HStack(spacing:18) {
                                Image(systemName:"waterbottle.fill").font(.system(size:42)).foregroundStyle(LabColor.orange)
                                VStack(alignment:.leading,spacing:5) {Text("拿起\(bath.name)液").font(.headline);Text(chosenBottle == roll.bathIndex ? "已拿到罐口旁" : "从药液架取用").font(.subheadline).foregroundStyle(LabColor.muted)}
                                Spacer()
                                if chosenBottle == roll.bathIndex {Image(systemName:"checkmark.circle.fill").foregroundStyle(LabColor.orange)}
                            }.padding(14).background(LabColor.raised,in:RoundedRectangle(cornerRadius:16))
                        }.buttonStyle(.plain).accessibilityIdentifier("chooseBottle")
                        Button {store.act(.pour)} label:{Label("倒入药液",systemImage:"drop.fill").frame(maxWidth:.infinity)}
                            .buttonStyle(LabButton()).disabled(chosenBottle != roll.bathIndex).accessibilityIdentifier("pour")
                    case .agitate:
                        TimelineView(.periodic(from:.now,by:1)){context in
                            Text(String(format:"00:%02d",roll.remaining(at:context.date))).font(.system(size:45,weight:.light,design:.monospaced)).foregroundStyle(LabColor.orange)
                            Text("搅动 \(roll.inversions) / \(bath.inversions) 次").font(.headline)
                            Button {store.act(.invert)} label:{Label("翻转显影罐",systemImage:"arrow.triangle.2.circlepath").frame(maxWidth:.infinity)}
                                .buttonStyle(LabButton(secondary:true)).accessibilityIdentifier("invert")
                            Button {store.act(.prepareDrain)} label:{Text("提罐准备放液").frame(maxWidth:.infinity)}
                                .buttonStyle(LabButton()).disabled(roll.remaining(at:context.date)>0 || roll.inversions<bath.inversions).accessibilityIdentifier("finishBath")
                        }
                    case .drain:
                        Text("这段药浴已完成。先把旧药液倒出，再加入下一种。").foregroundStyle(LabColor.muted)
                        Button {store.act(.drain)} label:{Label("倾倒并排空罐体",systemImage:"drop.triangle").frame(maxWidth:.infinity)}
                            .buttonStyle(LabButton()).accessibilityIdentifier("drain")
                    }
                } else if roll.stage == .dry {
                    Text("让胶片安静晾干").font(.title2.bold())
                    TimelineView(.periodic(from:.now,by:1)){context in
                        Text("\(roll.remaining(at:context.date)) 秒").font(.system(size:44,weight:.light,design:.monospaced)).foregroundStyle(LabColor.orange)
                        primary("取下干燥胶片",.finishDry).disabled(roll.remaining(at:context.date)>0)
                    }
                } else if let item = darkroomAction(roll) {
                    Text(item.1).font(.title2.bold())
                    Text(item.2).foregroundStyle(LabColor.muted).lineSpacing(6)
                    primary(item.1,item.0)
                }
            }
        }
    }
    private func primary(_ title: String,_ action: RollAction) -> some View {
        Button {store.act(action)} label:{Text(title).frame(maxWidth:.infinity)}.buttonStyle(LabButton()).accessibilityIdentifier("primaryAction")
    }
    private func darkroomAction(_ roll: FilmRoll) -> (RollAction,String,String)? {
        switch roll.stage {
        case .bag:return(.closeBag,"拉好暗袋拉链","把胶卷、片芯与显影罐放入暗袋，再封好拉链。")
        case .openCanister:return(.openCanister,roll.camera.format == .medium ? "解开背纸" : "打开胶卷暗盒","保持全黑，将胶片从保护包装中取出。")
        case .trim:return(.trim,"裁好片头","让片头平整，准备送进片芯导槽。")
        case .tank:return(.placeTank,"把片芯放入罐体","将盘好的胶片随片芯放入显影罐。")
        case .seal:return(.seal,"盖紧避光罐盖","封好罐体后，才可以离开全黑环境开始加液。")
        case .hang:return(.hang,"夹住两端，悬挂晾干","冲洗结束，用胶片夹悬挂，等待表面水分干燥。")
        default:return nil
        }
    }
}
