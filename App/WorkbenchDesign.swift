import SwiftUI

enum LabColor {
    static let background = Color(red:0.075,green:0.085,blue:0.087)
    static let surface = Color(red:0.12,green:0.135,blue:0.14)
    static let raised = Color(red:0.17,green:0.185,blue:0.19)
    static let cream = Color(red:0.93,green:0.90,blue:0.82)
    static let brass = Color(red:0.83,green:0.68,blue:0.40)
    static let orange = Color(red:0.94,green:0.37,blue:0.18)
    static let muted = Color(red:0.62,green:0.65,blue:0.64)
    static func accent(_ value: String) -> Color {
        switch value { case "orange": return orange; case "silver": return Color(white:0.76); case "mint": return .mint; default: return brass }
    }
}
struct WorkCard<Content: View>: View {
    @ViewBuilder var content: Content
    var body: some View {
        content.padding(22).frame(maxWidth:.infinity,alignment:.leading)
            .background(LabColor.surface,in:RoundedRectangle(cornerRadius:22))
            .overlay(RoundedRectangle(cornerRadius:22).stroke(.white.opacity(0.06),lineWidth:1))
    }
}
struct LabButton: ButtonStyle {
    @Environment(\.isEnabled) private var enabled
    var secondary = false
    func makeBody(configuration: Configuration) -> some View {
        configuration.label.font(.headline).frame(minHeight:48).padding(.horizontal,20)
            .foregroundStyle(secondary ? LabColor.cream : LabColor.background)
            .background(secondary ? LabColor.raised : LabColor.brass,in:RoundedRectangle(cornerRadius:13))
            .opacity(enabled ? (configuration.isPressed ? 0.65 : 1) : 0.32)
    }
}
struct WheelControl: View {
    var title: String; var count: Int; var total: Int; var identifier: String; var action: () -> Void
    var body: some View {
        VStack(spacing:16) {
            Button(action:action) {
                ZStack {
                    Circle().fill(LinearGradient(colors:[.gray,.black,.gray.opacity(0.6)],startPoint:.topLeading,endPoint:.bottomTrailing))
                    ForEach(0..<24) { i in
                        Capsule().fill(LabColor.cream.opacity(0.5)).frame(width:2,height:11).offset(y:-55).rotationEffect(.degrees(Double(i)*15))
                    }
                    Circle().fill(LabColor.background).padding(17)
                    Image(systemName:"arrow.clockwise").font(.system(size:35,weight:.light)).foregroundStyle(LabColor.brass)
                        .rotationEffect(.degrees(Double(count)*72))
                }.frame(width:130,height:130).contentShape(Circle())
            }.buttonStyle(.plain).accessibilityLabel(title).accessibilityIdentifier(identifier)
                .simultaneousGesture(DragGesture(minimumDistance:20).onEnded { value in
                    if abs(value.translation.width)+abs(value.translation.height) > 35 { action() }
                })
            Text("\(title) · \(count)/\(total)").font(.headline)
            Text("拖动旋钮，或每次点按转动一格").font(.subheadline).foregroundStyle(LabColor.muted)
        }.frame(maxWidth:.infinity).padding(.vertical,12)
    }
}
struct FilmCanister: View {
    let stock: FilmStock
    var body: some View {
        VStack(spacing:0) {
            RoundedRectangle(cornerRadius:4).fill(Color(white:0.35)).frame(width:55,height:10)
            VStack(alignment:.leading,spacing:5) {
                Text(stock.process == .mono ? "SILVER / BW" : stock.process == .slide ? "CHROME / E6" : "COLOR / C41")
                    .font(.system(size:9,weight:.bold,design:.monospaced))
                Text("\(stock.iso)").font(.system(size:33,weight:.black,design:.rounded))
                Text(stock.name).font(.system(size:9,weight:.bold,design:.monospaced)).lineLimit(1)
            }.foregroundStyle(.black).padding(10).frame(width:98,height:100,alignment:.leading)
                .background(stock.process == .mono ? Color(white:0.82) : stock.process == .slide ? Color(red:0.48,green:0.76,blue:0.65) : LabColor.brass)
                .clipShape(RoundedRectangle(cornerRadius:8))
            Capsule().fill(.black).frame(width:92,height:9)
        }.shadow(color:.black.opacity(0.4),radius:14,y:8)
    }
}
struct CameraIllustration: View {
    let camera: CameraModel
    var loaded: Bool = false
    var backOpen: Bool = false
    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius:25).fill(.black.opacity(0.2)).frame(height:250).offset(y:12)
            RoundedRectangle(cornerRadius:22).fill(LinearGradient(colors:[Color(white:0.32),Color(white:0.12)],startPoint:.top,endPoint:.bottom))
                .frame(height:240).overlay(RoundedRectangle(cornerRadius:22).stroke(Color(white:0.4),lineWidth:2))
            VStack(spacing:0) {
                HStack {
                    Circle().fill(.gray.gradient).frame(width:35,height:35)
                    Spacer()
                    Text(camera.name).font(.system(.headline,design:.monospaced)).foregroundStyle(.black.opacity(0.8))
                    Spacer()
                    Circle().fill(LabColor.orange.gradient).frame(width:22,height:22)
                }.padding(.horizontal,22).frame(height:54)
                    .background(LinearGradient(colors:[LabColor.accent(camera.accent),LabColor.accent(camera.accent).opacity(0.7)],startPoint:.top,endPoint:.bottom))
                ZStack {
                    Rectangle().fill(Color(white:0.075))
                    if backOpen {
                        HStack(spacing:20) {
                            RoundedRectangle(cornerRadius:7).fill(loaded ? LabColor.brass : Color(white:0.2)).frame(width:52,height:95)
                            VStack(spacing:5) {
                                HStack(spacing:10) { ForEach(0..<8) { _ in Rectangle().fill(LabColor.brass).frame(width:8,height:9) } }
                                Rectangle().fill(loaded ? Color(red:0.38,green:0.19,blue:0.10) : .black).frame(height:65)
                                HStack(spacing:10) { ForEach(0..<8) { _ in Rectangle().fill(LabColor.brass).frame(width:8,height:9) } }
                            }
                            RoundedRectangle(cornerRadius:7).fill(Color(white:0.28)).frame(width:32,height:95)
                        }.padding(24)
                    } else {
                        HStack {
                            RoundedRectangle(cornerRadius:4).fill(Color(red:0.15,green:0.26,blue:0.25)).frame(width:65,height:32)
                            Spacer()
                            Text(camera.format.rawValue).font(.system(.headline,design:.monospaced)).foregroundStyle(LabColor.brass)
                        }.padding(22)
                        LensView().frame(width:camera.body == "compact" ? 125 : 170,height:camera.body == "compact" ? 125 : 170)
                        if camera.body == "tlr" { LensView().frame(width:75,height:75).offset(y:-70) }
                    }
                }.frame(height:170)
                Rectangle().fill(Color(white:0.36)).frame(height:16)
            }.clipShape(RoundedRectangle(cornerRadius:20))
            if camera.body == "slr" {
                RoundedRectangle(cornerRadius:8).fill(LabColor.accent(camera.accent)).frame(width:105,height:38).offset(y:-135)
            }
        }.frame(height:290).padding(.horizontal,14)
    }
}
private struct LensView: View {
    var body: some View {
        ZStack {
            Circle().fill(LinearGradient(colors:[.black,Color(white:0.45),.black],startPoint:.topLeading,endPoint:.bottomTrailing))
            Circle().stroke(Color(white:0.3),lineWidth:10).padding(9)
            Circle().fill(.black).padding(22)
            Circle().fill(RadialGradient(colors:[Color(red:0.12,green:0.31,blue:0.34),.black,Color(red:0.23,green:0.12,blue:0.31)],center:.center,startRadius:0,endRadius:70)).padding(32)
            Ellipse().fill(.white.opacity(0.13)).frame(width:28,height:48).rotationEffect(.degrees(35)).offset(x:-20,y:-20)
            Circle().stroke(LabColor.brass.opacity(0.6),lineWidth:1).padding(18)
        }
    }
}
struct PhotoTile: View {
    let file: String
    var negative = false
    @State private var image: UIImage?
    var body: some View {
        Group {
            if let image {
                if negative { Image(uiImage:image).resizable().scaledToFit().colorInvert().overlay(.orange.opacity(0.25)).clipped() }
                else { Image(uiImage:image).resizable().scaledToFit() }
            } else { Rectangle().fill(.black.opacity(0.5)).overlay(ProgressView()) }
        }.task(id:file) {
            let url = StudioDisk.url(file)
            image = await Task.detached {FilmImaging.thumbnail(url)}.value
        }
    }
}
struct EmptyWorkbench: View {
    let title: String; let text: String; var icon = "camera.aperture"
    var body: some View {
        VStack(spacing:20) {
            Image(systemName:icon).font(.system(size:50,weight:.ultraLight)).foregroundStyle(LabColor.brass)
            Text(title).font(.title2.bold())
            Text(text).font(.body).foregroundStyle(LabColor.muted).multilineTextAlignment(.center)
        }.padding(44).frame(maxWidth:.infinity,minHeight:300)
    }
}
