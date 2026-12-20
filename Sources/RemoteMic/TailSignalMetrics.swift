import Foundation
struct TailSignalMetrics {
    private(set) var sampleCount = 0
    private(set) var nonZeroSampleCount = 0
    private(set) var peak = 0
    private var squares: Double = 0
    var rms: Int { sampleCount == 0 ? 0 : Int((squares / Double(sampleCount)).squareRoot()) }
    mutating func append(_ samples: [Int16]) {
        for sample in samples {
            sampleCount += 1
            if sample != 0 { nonZeroSampleCount += 1 }
            peak = max(peak, abs(Int(sample)))
            squares += Double(sample) * Double(sample)
        }
    }
}
