import UIKit

/// Hand-drawn intraday line chart using Core Graphics / UIBezierPath (no chart libraries).
final class IntradayChartView: UIView {
    var points: [PricePoint] = [] {
        didSet { setNeedsDisplay() }
    }

    var lineColor: UIColor = .systemBlue {
        didSet { setNeedsDisplay() }
    }

    override init(frame: CGRect) {
        super.init(frame: frame)
        backgroundColor = .clear
        isOpaque = false
        contentMode = .redraw
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func draw(_ rect: CGRect) {
        guard let context = UIGraphicsGetCurrentContext(), points.count >= 2 else {
            drawEmptyState(in: rect)
            return
        }

        let prices = points.map(\.price)
        guard let minPrice = prices.min(), let maxPrice = prices.max() else { return }

        let inset = UIEdgeInsets(top: 12, left: 8, bottom: 12, right: 8)
        let plot = rect.inset(by: inset)
        let range = max(maxPrice - minPrice, 0.01)

        let path = UIBezierPath()
        path.lineWidth = 2
        path.lineJoinStyle = .round
        path.lineCapStyle = .round

        for (index, point) in points.enumerated() {
            let x = plot.minX + CGFloat(index) / CGFloat(points.count - 1) * plot.width
            let normalized = CGFloat((point.price - minPrice) / range)
            let y = plot.maxY - normalized * plot.height
            let cgPoint = CGPoint(x: x, y: y)
            if index == 0 {
                path.move(to: cgPoint)
            } else {
                path.addLine(to: cgPoint)
            }
        }

        // Fill under the curve
        if let fillPath = path.copy() as? UIBezierPath {
            fillPath.addLine(to: CGPoint(x: plot.maxX, y: plot.maxY))
            fillPath.addLine(to: CGPoint(x: plot.minX, y: plot.maxY))
            fillPath.close()
            context.saveGState()
            fillPath.addClip()
            let colors = [
                lineColor.withAlphaComponent(0.22).cgColor,
                lineColor.withAlphaComponent(0.02).cgColor
            ] as CFArray
            if let gradient = CGGradient(
                colorsSpace: CGColorSpaceCreateDeviceRGB(),
                colors: colors,
                locations: [0, 1]
            ) {
                context.drawLinearGradient(
                    gradient,
                    start: CGPoint(x: plot.midX, y: plot.minY),
                    end: CGPoint(x: plot.midX, y: plot.maxY),
                    options: []
                )
            }
            context.restoreGState()
        }

        lineColor.setStroke()
        path.stroke()

        // Baseline
        let baseline = UIBezierPath()
        baseline.move(to: CGPoint(x: plot.minX, y: plot.maxY))
        baseline.addLine(to: CGPoint(x: plot.maxX, y: plot.maxY))
        UIColor.separator.setStroke()
        baseline.lineWidth = 1
        baseline.stroke()
    }

    private func drawEmptyState(in rect: CGRect) {
        let paragraph = NSMutableParagraphStyle()
        paragraph.alignment = .center
        let attrs: [NSAttributedString.Key: Any] = [
            .font: UIFont.systemFont(ofSize: 13, weight: .regular),
            .foregroundColor: UIColor.secondaryLabel,
            .paragraphStyle: paragraph
        ]
        let text = "No chart data"
        let size = (text as NSString).size(withAttributes: attrs)
        let origin = CGPoint(x: rect.midX - size.width / 2, y: rect.midY - size.height / 2)
        (text as NSString).draw(at: origin, withAttributes: attrs)
    }
}
