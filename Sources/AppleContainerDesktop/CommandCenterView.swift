import SwiftUI

struct CommandCenterView: View {
    @EnvironmentObject private var store: AppStore
    @State private var category = ContainerCommandCatalog.all.first?.category ?? "Containers"
    @State private var selectedID = ContainerCommandCatalog.all.first?.id ?? ""
    @State private var flags: Set<String> = []
    @State private var values: [String: String] = [:]
    @State private var positionalText = ""
    @State private var stdin = ""
    @State private var output = ""
    @State private var filter = ""

    private var categorySpecs: [ContainerCommandSpec] {
        ContainerCommandCatalog.all
            .filter { $0.category == category }
            .filter { filter.isEmpty || $0.title.localizedCaseInsensitiveContains(filter) || $0.id.localizedCaseInsensitiveContains(filter) }
    }

    private var selectedSpec: ContainerCommandSpec {
        if let spec = ContainerCommandCatalog.all.first(where: { $0.id == selectedID }) {
            return spec
        }
        return categorySpecs.first ?? ContainerCommandCatalog.all[0]
    }

    private var args: [String] {
        ContainerCommandCatalog.args(for: selectedSpec, flags: flags, values: values, positionalText: positionalText)
    }

    private var preview: String {
        ContainerCommandCatalog.preview(args: args)
    }

    var body: some View {
        HStack(spacing: 0) {
            VStack(alignment: .leading, spacing: 12) {
                PageHeader("Command Center", subtitle: "Every Apple container CLI command exposed as a GUI form") {
                    Button {
                        Task { await runSelectedCommand() }
                    } label: {
                        Label("Run", systemImage: "play.fill")
                    }
                    .buttonStyle(.borderedProminent)
                }

                HStack {
                    Picker("Category", selection: $category) {
                        ForEach(ContainerCommandCatalog.categories, id: \.self) { category in
                            Text(category).tag(category)
                        }
                    }
                    .frame(width: 220)
                    .onChange(of: category) {
                        selectFirstInCategory()
                    }

                    TextField("Filter", text: $filter)
                        .textFieldStyle(.roundedBorder)
                }

                List(selection: $selectedID) {
                    ForEach(categorySpecs) { spec in
                        VStack(alignment: .leading, spacing: 4) {
                            Text(spec.title)
                                .font(.headline)
                            Text(spec.usage)
                                .font(.system(.caption, design: .monospaced))
                                .foregroundStyle(.secondary)
                            Text(spec.summary)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        .padding(.vertical, 5)
                        .tag(spec.id)
                    }
                }
                .listStyle(.inset)
            }
            .pagePadding()
            .frame(minWidth: 430)

            Divider()

            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    Text(selectedSpec.title)
                        .font(.title2)
                        .fontWeight(.semibold)
                    Text(selectedSpec.summary)
                        .foregroundStyle(.secondary)

                    CommandPreviewView(command: preview)

                    Card {
                        VStack(alignment: .leading, spacing: 10) {
                            Text("Arguments")
                                .font(.headline)
                            Text(selectedSpec.positionalHelp.isEmpty ? "No positional arguments." : selectedSpec.positionalHelp)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                            TextField("Shell-style arguments", text: $positionalText)
                                .textFieldStyle(.roundedBorder)
                        }
                    }

                    if !selectedSpec.options.isEmpty {
                        Card {
                            VStack(alignment: .leading, spacing: 14) {
                                Text("Options")
                                    .font(.headline)
                                ForEach(selectedSpec.options) { option in
                                    CommandOptionRow(
                                        option: option,
                                        flagValue: flagBinding(option.id),
                                        textValue: valueBinding(option.id)
                                    )
                                    if option.id != selectedSpec.options.last?.id {
                                        Divider()
                                    }
                                }
                            }
                        }
                    }

                    Card {
                        VStack(alignment: .leading, spacing: 10) {
                            Text("Standard Input")
                                .font(.headline)
                            Text("Use this for commands such as `registry login --password-stdin`.")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                            TextEditor(text: $stdin)
                                .font(.system(.caption, design: .monospaced))
                                .frame(minHeight: 70)
                        }
                    }

                    HStack {
                        Button {
                            resetDraft()
                        } label: {
                            Label("Reset", systemImage: "arrow.counterclockwise")
                        }
                        Spacer()
                        Button {
                            copyPreview()
                        } label: {
                            Label("Copy", systemImage: "doc.on.doc")
                        }
                        Button {
                            Task { await runSelectedCommand() }
                        } label: {
                            Label("Run", systemImage: "terminal")
                        }
                        .buttonStyle(.borderedProminent)
                    }

                    Text("Output")
                        .font(.headline)
                    OutputView(text: output)
                        .frame(minHeight: 260)
                }
                .pagePadding()
            }
            .frame(minWidth: 560)
        }
        .onAppear {
            if selectedID.isEmpty {
                selectFirstInCategory()
            }
        }
    }

    private func flagBinding(_ id: String) -> Binding<Bool> {
        Binding {
            flags.contains(id)
        } set: { newValue in
            if newValue {
                flags.insert(id)
            } else {
                flags.remove(id)
            }
        }
    }

    private func valueBinding(_ id: String) -> Binding<String> {
        Binding {
            values[id] ?? ""
        } set: { newValue in
            values[id] = newValue
        }
    }

    private func selectFirstInCategory() {
        if let first = categorySpecs.first {
            selectedID = first.id
            resetDraft()
        }
    }

    private func resetDraft() {
        flags = []
        values = [:]
        positionalText = ""
        stdin = ""
    }

    private func copyPreview() {
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(preview, forType: .string)
    }

    private func runSelectedCommand() async {
        let result = await store.runAction(args, timeout: 1_800, stdin: stdin.nilIfBlank, refreshAfter: true)
        output = result.combinedOutput.nilIfBlank ?? "Command completed with no output."
    }
}

struct CommandPreviewView: View {
    var command: String

    var body: some View {
        Card {
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text("Command Preview")
                        .font(.headline)
                    Spacer()
                    Image(systemName: "terminal")
                        .foregroundStyle(.secondary)
                }
                Text(command)
                    .font(.system(.caption, design: .monospaced))
                    .textSelection(.enabled)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
    }
}

struct CommandOptionRow: View {
    var option: CommandOptionSpec
    @Binding var flagValue: Bool
    @Binding var textValue: String

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(alignment: .firstTextBaseline) {
                Text(option.displayName)
                    .font(.system(.subheadline, design: .monospaced))
                    .fontWeight(.medium)
                if !option.valueName.isEmpty {
                    Text("<\(option.valueName)>")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
            }
            Text(option.help)
                .font(.caption)
                .foregroundStyle(.secondary)

            switch option.kind {
            case .flag:
                Toggle("Enabled", isOn: $flagValue)
            case .value:
                TextField(option.valueName, text: $textValue)
                    .textFieldStyle(.roundedBorder)
            case .repeatableValue:
                TextEditor(text: $textValue)
                    .font(.system(.caption, design: .monospaced))
                    .frame(minHeight: 54)
                    .overlay(
                        RoundedRectangle(cornerRadius: 6, style: .continuous)
                            .stroke(.quaternary)
                    )
                Text("Enter one value per line, or comma-separated.")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
        }
    }
}
