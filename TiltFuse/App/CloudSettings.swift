import SwiftUI
import UniformTypeIdentifiers

private struct ProgressDocument: FileDocument {
    static var readableContentTypes: [UTType] { [.json] }
    let data: Data
    init(_ data: Data) { self.data = data }
    init(configuration: ReadConfiguration) throws {
        guard let bytes = configuration.file.regularFileContents else { throw CocoaError(.fileReadCorruptFile) }
        data = bytes
    }
    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper {
        FileWrapper(regularFileWithContents: data)
    }
}

struct CloudSettings: View {
    @Environment(\.gameLanguage) private var language
    @ObservedObject var cloud: ProgressCloud
    let close: () -> Void
    @State private var document: ProgressDocument?
    @State private var exporting = false
    @State private var failed = false

    var body: some View {
        RushPage {
            VStack(spacing: 14) {
                RushHeader(title: CloudCopy.title.text(language), symbol: "icloud.fill", accent: TiltFuseColors.rushBlue)
                VStack(alignment: .leading, spacing: 14) {
                    Toggle(CloudCopy.title.text(language), isOn: Binding(
                        get: { cloud.enabled },
                        set: { enabled in cloud.setEnabled(enabled) }
                    ))
                        .font(.system(.headline, design: .rounded, weight: .heavy))
                        .tint(TiltFuseColors.mint).disabled(cloud.busy)
                    Text(CloudCopy.detail.text(language))
                    Label(CloudCopy.spend.text(language), systemImage: "star.fill")
                        .foregroundStyle(TiltFuseColors.mutedInk)
                }
                .font(.system(.subheadline, design: .rounded, weight: .medium))
                .fixedSize(horizontal: false, vertical: true)
                .padding(18).arcadeCard()
                HStack(spacing: 9) {
                    if cloud.busy { ProgressView() }
                    Text(cloud.status.text(language))
                    if cloud.status == .synced, let date = cloud.lastSync {
                        Text(date, style: .time).monospacedDigit()
                    }
                }
                .font(.system(.subheadline, design: .rounded, weight: .bold))
                .multilineTextAlignment(.center)
                if cloud.enabled {
                    MenuAction(CloudCopy.sync.text(language), symbol: "arrow.triangle.2.circlepath") { cloud.refresh() }
                        .disabled(cloud.busy)
                }
                MenuAction(CloudCopy.export.text(language), symbol: "square.and.arrow.up", primary: false) {
                    document = cloud.export().map(ProgressDocument.init)
                    failed = document == nil
                    exporting = !failed
                }
                if failed { Text(CloudCopy.exportFailure.text(language)).foregroundStyle(TiltFuseColors.pink) }
                MenuAction(language(.close), symbol: "chevron.backward", primary: false, action: close)
            }
        }
        .fileExporter(isPresented: $exporting, document: document, contentType: .json,
                      defaultFilename: "DropRush") { result in
            if case .failure = result { failed = true }
            document = nil
        }
    }
}
