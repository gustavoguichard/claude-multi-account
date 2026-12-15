import CoreImage
import Foundation
import ImageIO
import UniformTypeIdentifiers

let args = CommandLine.arguments
guard args.count == 4, let angle = Double(args[3]) else {
  FileHandle.standardError.write("usage: hue <in.png> <out.png> <radians>\n".data(using: .utf8)!)
  exit(64)
}
guard let input = CIImage(contentsOf: URL(fileURLWithPath: args[1])) else { exit(66) }
let filter = CIFilter(name: "CIHueAdjust")!
filter.setValue(input, forKey: kCIInputImageKey)
filter.setValue(angle, forKey: "inputAngle")
let context = CIContext()
guard let output = filter.outputImage,
  let image = context.createCGImage(output, from: input.extent),
  let dest = CGImageDestinationCreateWithURL(
    URL(fileURLWithPath: args[2]) as CFURL, UTType.png.identifier as CFString, 1, nil)
else { exit(70) }
CGImageDestinationAddImage(dest, image, nil)
exit(CGImageDestinationFinalize(dest) ? 0 : 70)
