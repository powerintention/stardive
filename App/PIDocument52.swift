import UIKit
import PDFKit

struct PIPage52: Codable {
    let title: String
    let label: String
    let body: String
    let footer: String
}

@MainActor enum PIDocument52 {
    static func render(_ input: String, directory: URL) throws -> URL {
        let data = Data(input.utf8)
        guard data.count <= 64000 else { throw CocoaError(.fileReadTooLarge) }
        let pages = try JSONDecoder().decode([PIPage52].self, from: data)
        guard (1...12).contains(pages.count) else { throw CocoaError(.fileReadCorruptFile) }
        let paper = CGRect(x: 0, y: 0, width: 595, height: 842)
        let ink = UIColor(red: 0.045, green: 0.15, blue: 0.21, alpha: 1)
        let teal = UIColor(red: 0.02, green: 0.39, blue: 0.36, alpha: 1)
        let fmt = UIGraphicsPDFRendererFormat()
        fmt.documentInfo = [kCGPDFContextCreator as String: "Stardive"]
        let renderer = UIGraphicsPDFRenderer(bounds: paper, format: fmt)
        var fits = true
        let result = renderer.pdfData { ctx in
            for (i,p) in pages.enumerated() {
                ctx.beginPage()
                func draw(_ s: String, _ y: CGFloat, _ h: CGFloat, _ font: UIFont, _ color: UIColor) {
                    let rect = CGRect(x: 44, y: y, width: 507, height: h)
                    let style = NSMutableParagraphStyle()
                    style.lineSpacing = 4
                    style.lineBreakMode = .byWordWrapping
                    let a = NSAttributedString(string: s, attributes: [.font: font,.foregroundColor: color,.paragraphStyle: style])
                    let opts: NSStringDrawingOptions = [.usesLineFragmentOrigin,.usesFontLeading]
                    let box = a.boundingRect(with: CGSize(width: rect.width,height: 10000), options: opts, context: nil)
                    if box.height > h || box.width > rect.width + 1 || s.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty { fits = false; return }
                    a.draw(with: rect, options: opts, context: nil)
                }
                teal.setFill()
                ctx.cgContext.fill(CGRect(x: 44,y: 42,width: 48,height: 5))
                draw(p.label,65,46,.systemFont(ofSize: 12,weight: .bold),teal)
                draw(p.title,118,92,.systemFont(ofSize: 28,weight: .bold),ink)
                draw(p.body,222,462,.systemFont(ofSize: 15),ink)
                teal.setFill()
                ctx.cgContext.fill(CGRect(x: 44,y: 709,width: 507,height: 1))
                draw(p.footer,730,50,.systemFont(ofSize: 14,weight: .semibold),teal)
                draw("STARDIVE     /     PI                                          \(i+1)   /   \(pages.count)",790,24,.systemFont(ofSize: 10,weight: .medium),ink)
            }
        }
        guard fits, let check = PDFDocument(data: result), check.pageCount == pages.count else { throw CocoaError(.fileWriteUnknown) }
        for i in pages.indices {
            guard let text = check.page(at: i)?.string, !text.isEmpty else {throw CocoaError(.fileReadCorruptFile)}
        }
        let url = directory.appendingPathComponent("PI-"+String(UUID().uuidString.prefix(8))+".pdf")
        try result.write(to: url, options: [.atomic,.completeFileProtection])
        guard try Data(contentsOf: url) == result else {throw CocoaError(.fileReadCorruptFile)}
        return url
    }
}
