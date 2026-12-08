import UIKit
import CoreImage
import ImageIO

enum FilmImaging {
    static func encode(_ image: UIImage) throws -> Data {
        let scale = min(1,2400/max(image.size.width,image.size.height))
        guard image.size.width > 0, image.size.height > 0 else { throw FilmError.message("图片尺寸无效。") }
        let size = CGSize(width:max(1,image.size.width*scale),height:max(1,image.size.height*scale))
        let format = UIGraphicsImageRendererFormat(); format.scale = 1; format.opaque = true
        let normalized = UIGraphicsImageRenderer(size:size,format:format).image { _ in image.draw(in:CGRect(origin:.zero,size:size)) }
        guard let data = normalized.jpegData(compressionQuality:0.94) else { throw FilmError.message("无法编码照片。") }
        return data
    }
    static func decode(_ data: Data, maxSize: Int = 2400) throws -> UIImage {
        guard data.count <= 40_000_000, let source = CGImageSourceCreateWithData(data as CFData,nil),
              let image = CGImageSourceCreateThumbnailAtIndex(source,0,[kCGImageSourceCreateThumbnailFromImageAlways:true,
                    kCGImageSourceCreateThumbnailWithTransform:true,kCGImageSourceThumbnailMaxPixelSize:maxSize] as CFDictionary) else {
            throw FilmError.message("无法读取该图片，请选择 40 MB 以内的照片。")
        }
        return UIImage(cgImage:image)
    }
    static func thumbnail(_ url: URL, size: Int = 640) -> UIImage? {
        guard let source = CGImageSourceCreateWithURL(url as CFURL,nil),
              let image = CGImageSourceCreateThumbnailAtIndex(source,0,[kCGImageSourceCreateThumbnailFromImageAlways:true,
                kCGImageSourceCreateThumbnailWithTransform:true,kCGImageSourceThumbnailMaxPixelSize:size] as CFDictionary) else { return nil }
        return UIImage(cgImage:image)
    }
    static func render(url: URL, stock: FilmStock, aspect: Double, exposure: Exposure,
                       push: Int, scanEV: Double, warmth: Double, seed: Int) throws -> Data {
        guard let source = CIImage(contentsOf:url) else { throw FilmError.message("原片无法读取。") }
        let extent = source.extent
        var rect = extent
        if extent.width/extent.height > aspect {
            rect.size.width = extent.height*aspect
            rect.origin.x += (extent.width-rect.width)/2
        } else {
            rect.size.height = extent.width/aspect
            rect.origin.y += (extent.height-rect.height)/2
        }
        var image = source.cropped(to:rect).transformed(by:CGAffineTransform(translationX:-rect.minX,y:-rect.minY))
        let bounds = image.extent
        let ev = max(-3,min(3,exposure.lightError(stockISO:stock.iso)+scanEV+Double(push)*0.20))
        image = image.applyingFilter("CIExposureAdjust",parameters:["inputEV":ev])
        if stock.id == "ortho80" {
            image = image.applyingFilter("CIColorMatrix",parameters:["inputRVector":CIVector(x:0.65,y:0,z:0,w:0)])
        }
        image = image.applyingFilter("CIColorControls",parameters:["inputSaturation":stock.saturation,
            "inputContrast":stock.contrast+Double(push)*0.035,"inputBrightness":stock.id == "expired100" ? 0.035 : 0])
        if stock.process != .mono {
            let tint = stock.tint+warmth*0.16
            image = image.applyingFilter("CIColorMatrix",parameters:[
                "inputRVector":CIVector(x:1+tint*0.11,y:0,z:0,w:0),
                "inputGVector":CIVector(x:0,y:1,z:0,w:0),
                "inputBVector":CIVector(x:0,y:0,z:1-tint*0.17,w:0),
                "inputBiasVector":CIVector(x:0.008,y:0.004,z:0.012,w:0)])
        }
        if stock.halation > 0 {
            let glow = image.applyingFilter("CIColorControls",parameters:["inputSaturation":0,"inputContrast":2.8,"inputBrightness":-0.45])
                .applyingFilter("CIColorMatrix",parameters:["inputRVector":CIVector(x:1,y:0,z:0,w:0),
                    "inputGVector":CIVector(x:0.15,y:0,z:0,w:0),"inputBVector":CIVector(x:0.04,y:0,z:0,w:0),
                    "inputAVector":CIVector(x:0,y:0,z:0,w:stock.halation)])
                .clampedToExtent().applyingFilter("CIGaussianBlur",parameters:["inputRadius":10]).cropped(to:bounds)
            image = glow.applyingFilter("CIScreenBlendMode",parameters:[kCIInputBackgroundImageKey:image])
        }
        if exposure.focus < 0.8 {
            image = image.clampedToExtent().applyingFilter("CIGaussianBlur",parameters:["inputRadius":(1-exposure.focus)*5]).cropped(to:bounds)
        }
        let grain = min(0.5,max(0.02,stock.grain+Double(push)*0.04))
        if let noise = noise(seed:UInt64(seed+stock.iso),opacity:grain,bounds:bounds) {
            image = noise.applyingFilter("CISoftLightBlendMode",parameters:[kCIInputBackgroundImageKey:image])
        }
        image = image.applyingFilter("CIVignette",parameters:["inputIntensity":0.35,"inputRadius":1.5])
        let context = CIContext(options:[.cacheIntermediates:false])
        guard let output = context.createCGImage(image,from:bounds),
              let data = UIImage(cgImage:output).jpegData(compressionQuality:0.94) else { throw FilmError.message("成像未完成，请重试。") }
        return data
    }
    private static func noise(seed: UInt64, opacity: Double, bounds: CGRect) -> CIImage? {
        let side = 256
        var generator = seed+1
        var bytes = [UInt8](repeating:0,count:side*side*4)
        for i in 0..<(side*side) {
            generator = 2862933555777941757 &* generator &+ 3037000493
            let value = UInt8(truncatingIfNeeded:generator >> 32)
            bytes[i*4] = value; bytes[i*4+1] = value; bytes[i*4+2] = value; bytes[i*4+3] = 255
        }
        let noise = CIImage(bitmapData:Data(bytes),bytesPerRow:side*4,size:CGSize(width:side,height:side),format:.RGBA8,colorSpace:CGColorSpaceCreateDeviceRGB())
        return noise.applyingFilter("CIAffineTile").cropped(to:bounds)
            .applyingFilter("CIColorMatrix",parameters:["inputAVector":CIVector(x:0,y:0,z:0,w:opacity)])
    }
    static func practiceImage() -> UIImage {
        let size = CGSize(width:1600,height:1100)
        let format = UIGraphicsImageRendererFormat(); format.scale = 1
        return UIGraphicsImageRenderer(size:size,format:format).image { renderer in
            let context = renderer.cgContext
            let colors = [UIColor(red:0.16,green:0.29,blue:0.42,alpha:1).cgColor,
                          UIColor(red:0.90,green:0.56,blue:0.40,alpha:1).cgColor,
                          UIColor(red:0.97,green:0.81,blue:0.60,alpha:1).cgColor]
            if let gradient = CGGradient(colorsSpace:CGColorSpaceCreateDeviceRGB(),colors:colors as CFArray,locations:[0,0.65,1]) {
                context.drawLinearGradient(gradient,start:.zero,end:CGPoint(x:0,y:850),options:[])
            }
            UIColor(red:1,green:0.89,blue:0.66,alpha:1).setFill()
            context.fillEllipse(in:CGRect(x:1070,y:230,width:190,height:190))
            let hills = UIBezierPath(); hills.move(to:CGPoint(x:0,y:690))
            hills.addCurve(to:CGPoint(x:1600,y:670),controlPoint1:CGPoint(x:550,y:390),controlPoint2:CGPoint(x:1000,y:900))
            hills.addLine(to:CGPoint(x:1600,y:1100)); hills.addLine(to:CGPoint(x:0,y:1100)); hills.close()
            UIColor(red:0.12,green:0.29,blue:0.29,alpha:1).setFill(); hills.fill()
            UIColor(red:0.08,green:0.19,blue:0.25,alpha:1).setFill(); context.fill(CGRect(x:0,y:830,width:1600,height:270))
            for i in 0..<18 {
                UIColor(white:0.9,alpha:CGFloat(18-i)/160).setStroke()
                let y = 850+CGFloat(i)*13
                context.setLineWidth(2); context.move(to:CGPoint(x:700-CGFloat(i)*20,y:y))
                context.addLine(to:CGPoint(x:1400+CGFloat(i)*6,y:y)); context.strokePath()
            }
            UIColor(red:0.93,green:0.82,blue:0.64,alpha:1).setFill(); context.fill(CGRect(x:270,y:560,width:230,height:270))
            UIColor(red:0.55,green:0.24,blue:0.19,alpha:1).setFill()
            let roof = UIBezierPath(); roof.move(to:CGPoint(x:240,y:570)); roof.addLine(to:CGPoint(x:385,y:460)); roof.addLine(to:CGPoint(x:530,y:570)); roof.close(); roof.fill()
            UIColor(red:0.09,green:0.20,blue:0.22,alpha:1).setFill()
            context.fill(CGRect(x:310,y:625,width:55,height:70)); context.fill(CGRect(x:405,y:625,width:55,height:70)); context.fill(CGRect(x:362,y:735,width:52,height:95))
        }
    }
}
