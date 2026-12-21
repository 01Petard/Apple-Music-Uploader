// [INPUT]: AppKit 和 Core Graphics
// [OUTPUT]: build/AppIcon.iconset 多尺寸 PNG
// [POS]: 生成应用图标，交由 iconutil 打包
// [PROTOCOL]: Update this header on change, then check AGENTS.md
import AppKit

let tile = CGMutablePath()
tile.move(to: CGPoint(x: 512,y: 100))
for i in 0..<4 {
    let t = CGAffineTransform(translationX:512,y:512).rotated(by:CGFloat(i) * .pi/2)
    func p(_ x:CGFloat,_ y:CGFloat)->CGPoint { CGPoint(x:x,y:y).applying(t) }
    tile.addLine(to:p(152,-412))
    tile.addCurve(to:p(364,-364), control1:p(265,-412),control2:p(318,-410))
    tile.addCurve(to:p(412,-152),control1:p(410,-318),control2:p(412,-265))
}
tile.closeSubpath()
let note = CGMutablePath()
note.move(to:.init(x:537,y:383))
note.addLine(to:.init(x:537,y:625))
note.addLine(to:.init(x:449,y:625))
note.addCurve(to:.init(x:431,y:669),control1:.init(x:425,y:625),control2:.init(x:414,y:651))
note.addLine(to:.init(x:559,y:799))
note.addQuadCurve(to:.init(x:601,y:799),control:.init(x:580,y:820))
note.addLine(to:.init(x:729,y:669))
note.addCurve(to:.init(x:711,y:625),control1:.init(x:746,y:651),control2:.init(x:735,y:625))
note.addLine(to:.init(x:623,y:625))
note.addLine(to:.init(x:623,y:367))
note.addCurve(to:.init(x:438,y:227),control1:.init(x:623,y:269),control2:.init(x:544,y:227))
note.addCurve(to:.init(x:326,y:327),control1:.init(x:368,y:227),control2:.init(x:326,y:270))
note.addCurve(to:.init(x:423,y:435),control1:.init(x:326,y:386),control2:.init(x:362,y:419))
note.addLine(to:.init(x:537,y:461))
note.closeSubpath()

for size in [16,32,128,256,512] {
    for scale in 1...2 {
        let n = size * scale
        let unit = CGFloat(n)/1024
        let space = CGColorSpace(name:CGColorSpace.sRGB)!
        let c = CGContext(data:nil,width:n,height:n,bitsPerComponent:8,bytesPerRow:0,space:space,bitmapInfo:CGImageAlphaInfo.premultipliedLast.rawValue)!
        c.scaleBy(x:unit,y:unit)
        c.saveGState()
        c.setShadow(offset:CGSize(width:0,height:-14*unit),blur:23*unit,color:CGColor(gray:0,alpha:0.32))
        c.addPath(tile)
        c.setFillColor(CGColor(red:1,green:0.2,blue:0.32,alpha:1))
        c.fillPath()
        c.restoreGState()
        c.addPath(tile)
        c.clip()
        let gradient = CGGradient(colorSpace:space, colorComponents:[0.98,0.12,0.23,1, 1,0.38,0.48,1], locations:[0,1],count:2)!
        c.drawLinearGradient(gradient,start:.init(x:512,y:100),end:.init(x:512,y:924),options:[])
        c.addPath(tile)
        c.setStrokeColor(CGColor(gray:1,alpha:0.2))
        c.setLineWidth(5)
        c.strokePath()
        c.addPath(note)
        c.setFillColor(CGColor(gray:1,alpha:1))
        c.fillPath()

        // 裁剪到音符内部，让反向路径的投影只落在白色轮廓内。
        c.addPath(note)
        c.clip()
        c.setShadow(offset:CGSize(width:3*unit,height:-10*unit),blur:14*unit,color:CGColor(gray:0,alpha:0.48))
        c.addRect(CGRect(x:0,y:0,width:1024,height:1024))
        c.addPath(note)
        c.setFillColor(CGColor(gray:0,alpha:1))
        c.fillPath(using:.evenOdd)
        let name = "build/AppIcon.iconset/icon_\(size)x\(size)"+(scale==2 ? "@2x":"")+".png"
        try NSBitmapImageRep(cgImage:c.makeImage()!).representation(using:.png,properties:[:])!.write(to:URL(fileURLWithPath:name))
    }
}
