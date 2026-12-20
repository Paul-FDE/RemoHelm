import SwiftUI

/// 在与按键引线一致的坐标系中绘制 2 Pro，避免依赖第三方产品照片。
struct RemoteIllustration: View {
    private let shell = LinearGradient(stops: [
        .init(color: Color(white: 0.46), location: 0),
        .init(color: Color(white: 0.98), location: 0.06),
        .init(color: Color(white: 0.91), location: 0.17),
        .init(color: Color(white: 0.82), location: 0.78),
        .init(color: Color(white: 0.98), location: 0.94),
        .init(color: Color(white: 0.52), location: 1)
    ],startPoint: .leading, endPoint: .trailing)

    var body: some View {
        GeometryReader { frame in
            let scale = min(frame.size.width / 202, frame.size.height / 410)
            ZStack(alignment: .topLeading) {
                RoundedRectangle(cornerRadius: 13)
                    .fill(shell)
                    .overlay(RoundedRectangle(cornerRadius:13).stroke(.black.opacity(0.22), lineWidth:0.7))
                    .frame(width: 99, height: 386)
                    .shadow(color: .black.opacity(0.20), radius: 5, y: 5)
                    .position(x:101,y:206)
                key("power", x:78, y:41, width:23, light:true)
                key("mic.fill", x:127, y:41, width:23, light:true)
                key("", x:101, y:101, width:83)
                key("", x:101, y:101, width:42)
                glyph("chevron.up", x:101, y:73)
                glyph("chevron.down", x:101, y:129)
                glyph("chevron.left", x:73, y:101)
                glyph("chevron.right", x:129, y:101)
                key("chevron.left", x:82, y:160)
                key("house", x:82, y:197)
                key("line.3.horizontal", x:82, y:233)
                key("tv", x:122, y:233)
                key("", x:122, y:178, height:70)
                glyph("plus", x:122, y:160)
                glyph("minus", x:122, y:197)
            }.frame(width:202,height:410)
             .scaleEffect(scale,anchor:.topLeading)
        }.accessibilityHidden(true)
    }

    private func glyph(_ name:String, x:CGFloat, y:CGFloat) -> some View {
        Image(systemName:name).font(.system(size:12,weight:.semibold))
            .foregroundStyle(.white).position(x:x,y:y)
    }

    private func key(_ name:String, x:CGFloat, y:CGFloat, width:CGFloat=33,
                     height:CGFloat?=nil, light:Bool=false) -> some View {
        let outline = RoundedRectangle(cornerRadius: width / 2, style: .circular)
        return outline.fill(light ? Color(white: 0.58) : Color(white: 0.055))
            .overlay(outline.fill(LinearGradient(colors:light ? [.white,Color(white:0.80)] :
            [Color(white:0.27),Color(white:0.11)],startPoint:.topLeading,endPoint:.bottomTrailing)).padding(1))
            .overlay {
                if !name.isEmpty {
                    Image(systemName:name).font(.system(size:12,weight:.medium))
                        .foregroundStyle(light ? Color.black : Color.white)
                }
            }
            .frame(width:width,height:height ?? width)
            .shadow(color:.white.opacity(0.8),radius:0.5,y:1)
            .position(x:x,y:y)
    }
}
