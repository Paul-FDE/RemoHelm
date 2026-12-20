import AppKit

let bitmap = NSBitmapImageRep(bitmapDataPlanes:nil, pixelsWide:1024, pixelsHigh:1024,
    bitsPerSample:8, samplesPerPixel:4, hasAlpha:true, isPlanar:false,
    colorSpaceName:.deviceRGB, bytesPerRow:0, bitsPerPixel:0)!
let ctx = NSGraphicsContext(bitmapImageRep:bitmap)!
NSGraphicsContext.current = ctx
func color(_ v:Int) -> NSColor {
    NSColor(srgbRed:CGFloat(v>>16)/255,green:CGFloat((v>>8)&255)/255,blue:CGFloat(v&255)/255,alpha:1)
}
let tile = NSBezierPath(roundedRect:NSRect(x:100,y:100,width:824,height:824),xRadius:190,yRadius:190)
ctx.saveGraphicsState()
let shadow=NSShadow()
shadow.shadowBlurRadius=25
shadow.shadowOffset=NSSize(width:0,height:-12)
shadow.shadowColor=color(0x082a43).withAlphaComponent(0.32)
shadow.set()
color(0x113151).setFill()
tile.fill()
ctx.restoreGraphicsState()
NSGradient(colors:[color(0x13bcae),color(0x086b83),color(0x0d244d)])!.draw(in:tile,angle:-62)
tile.lineWidth=4
NSColor.white.withAlphaComponent(0.25).setStroke()
tile.stroke()
ctx.cgContext.translateBy(x:512,y:512)
func rect(_ x:CGFloat,_ y:CGFloat,_ w:CGFloat,_ h:CGFloat,_ r:CGFloat) -> NSBezierPath {
    NSBezierPath(roundedRect:NSRect(x:x-w/2,y:y-h/2,width:w,height:h),xRadius:r,yRadius:r)
}
func disc(_ x:CGFloat,_ y:CGFloat,_ r:CGFloat) -> NSBezierPath {
    NSBezierPath(ovalIn:NSRect(x:x-r,y:y-r,width:r*2,height:r*2))
}
func edge(_ p:NSBezierPath, _ tint:Int,_ w:CGFloat) {
    color(tint).setStroke()
    p.lineWidth=w
    p.lineCapStyle = .round
    p.lineJoinStyle = .round
    p.stroke()
}
func symbol(_ points:[(CGFloat,CGFloat)],_ tint:Int=0xf8fbff,_ w:CGFloat=8) {
    let p=NSBezierPath()
    for (i,v) in points.enumerated() {
        let point=NSPoint(x:v.0,y:v.1)
        if i == 0 { p.move(to:point) } else { p.line(to:point) }
    }
    edge(p,tint,w)
}
func key(_ x:CGFloat,_ y:CGFloat,_ r:CGFloat,_ height:CGFloat=0) {
    let path = height == 0 ? disc(x,y,r) : rect(x,y,2*r,height,r)
    edge(path,0xfafbf9,6)
    NSGradient(colors:[color(0x51565d),color(0x252931),color(0x171a1f)])!.draw(in:path,angle:-70)
    edge(path,0x14171e,4)
}
// 两组声波在小尺寸下也能看清。
for side in [-1,1] {
    for (i,h) in [76,162,94,44].enumerated() {
        color(0x96fff1).withAlphaComponent(0.94-CGFloat(i)*0.13).setFill()
        rect(CGFloat(side*(214+i*42)),0,23,CGFloat(h),12).fill()
    }
}
ctx.cgContext.rotate(by:-CGFloat.pi/7.8)
let body=rect(0,0,310,742,66)
ctx.saveGraphicsState()
shadow.shadowOffset=NSSize(width:4,height:-22)
shadow.shadowBlurRadius=34
shadow.shadowColor=color(0x03102a).withAlphaComponent(0.6)
shadow.set()
color(0x485063).setFill()
rect(0,-10,310,742,66).fill()
ctx.restoreGraphicsState()
NSGradient(colors:[0x767d88,0xf9f8f2,0xf4f2eb,0xd1d2d2,0xfaf9f4,0x969da7].map(color),
           atLocations:[0,0.058,0.2,0.84,0.95,1],colorSpace:.sRGB)!.draw(in:body,angle:0)
edge(body,0xf4f6fa,3)
for x:CGFloat in [-81,81] {
    let p=disc(x,310,35)
    NSGradient(colors:[color(0xffffff),color(0xcacdd0)])!.draw(in:p,angle:-80)
    edge(p,0x898e96,3)
}
let power=NSBezierPath()
power.appendArc(withCenter:NSPoint(x:-81,y:308),radius:16,startAngle:135,endAngle:405)
edge(power,0x20252a,6)
symbol([(-81,314),(-81,330)],0x20252a,6)
color(0x113841).setFill()
rect(81,316,15,25,7).fill()
let mic=NSBezierPath()
mic.appendArc(withCenter:NSPoint(x:81,y:313),radius:15,startAngle:180,endAngle:360)
edge(mic,0x113841,5)
symbol([(81,298),(81,290)],0x113841,5)
key(0,130,130)
edge(disc(0,130,69),0x61636a,4)
key(0,130,65)
for y:CGFloat in [-68,-185,-302] { key(-67,y,50) }
key(67,-126.5,50,217)
key(67,-302,50)
symbol([(-60,-51),(-78,-68),(-60,-85)])
symbol([(-84,-201),(-84,-181),(-67,-166),(-50,-181),(-50,-201),(-84,-201)],0xffffff,6)
for y:CGFloat in [-290,-302,-314] { symbol([(-84,y),(-50,y)],0xffffff,6) }
for y:CGFloat in [-68,-185] { symbol([(49,y),(85,y)]) }
symbol([(67,-50),(67,-86)])
edge(rect(67,-302,45,32,7),0xf8fbff,6)
symbol([(59,-324),(75,-324)],0xf8fbff,4)
ctx.flushGraphics()
try bitmap.representation(using:.png,properties:[:])!.write(to:URL(fileURLWithPath:CommandLine.arguments[1]))
