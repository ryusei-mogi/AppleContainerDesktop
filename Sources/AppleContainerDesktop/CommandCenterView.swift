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
    @State private var isRunning = false
    @State private var runningTitle = ""

    private let wideLayoutBreakpoint: CGFloat = 860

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
        GeometryReader { geometry in
            if geometry.size.width >= wideLayoutBreakpoint {
                wideLayout
            } else {
                compactLayout
            }
        }
        .onAppear {
            if selectedID.isEmpty {
                selectFirstInCategory()
            }
        }
    }

    private var pageHeader: some View {
        PageHeader("Command Center", subtitle: "Container CLI") {
            EmptyView()
        }
    }

    private var wideLayout: some View {
        HStack(spacing: 0) {
            VStack(alignment: .leading, spacing: 12) {
                pageHeader
                CommandStepHeader(step: 1, title: "Command", systemImage: "list.bullet")
                commandFilters
                commandList
            }
            .pagePadding()
            .frame(minWidth: 280, idealWidth: 320, maxWidth: 360)
            .frame(maxHeight: .infinity, alignment: .top)
            .disabled(isRunning)

            Divider()

            ScrollView {
                editorContent
                    .pagePadding()
                    .frame(maxWidth: .infinity, alignment: .topLeading)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }

    private var compactLayout: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                pageHeader
                CommandStepHeader(step: 1, title: "Command", systemImage: "list.bullet")

                VStack(alignment: .leading, spacing: 10) {
                    commandFilters
                    compactCommandPicker
                }
                .disabled(isRunning)

                editorContent
            }
            .pagePadding()
            .frame(maxWidth: 760)
            .frame(maxWidth: .infinity, alignment: .top)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private var commandFilters: some View {
        VStack(alignment: .leading, spacing: 8) {
            Picker("Category", selection: $category) {
                ForEach(ContainerCommandCatalog.categories, id: \.self) { category in
                    Text(category).tag(category)
                }
            }
            .onChange(of: category) {
                selectFirstInCategory()
            }

            TextField("Filter commands", text: $filter)
                .textFieldStyle(.roundedBorder)
                .accessibilityLabel("Filter commands")
        }
    }

    private var commandList: some View {
        List(selection: $selectedID) {
            ForEach(categorySpecs) { spec in
                VStack(alignment: .leading, spacing: 4) {
                    Text(spec.title)
                        .font(.headline)
                    Text(spec.usage)
                        .font(.system(.caption, design: .monospaced))
                        .foregroundStyle(.secondary)
                        .lineLimit(2)
                }
                .padding(.vertical, 5)
                .tag(spec.id)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("\(spec.title). \(spec.summary)")
            }
        }
        .listStyle(.inset)
        .overlay {
            if categorySpecs.isEmpty {
                Label("No matching commands", systemImage: "magnifyingglass")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
        }
    }

    private var compactCommandPicker: some View {
        Group {
            if categorySpecs.isEmpty {
                Label("No matching commands", systemImage: "magnifyingglass")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            } else {
                Picker("Command", selection: $selectedID) {
                    if !categorySpecs.contains(where: { $0.id == selectedID }) {
                        Text(selectedSpec.title).tag(selectedID)
                    }
                    ForEach(categorySpecs) { spec in
                        Text(spec.title).tag(spec.id)
                    }
                }
                .pickerStyle(.menu)
            }
        }
    }

    private var editorContent: some View {
        VStack(alignment: .leading, spacing: 18) {
            HStack {
                CommandStepHeader(step: 2, title: "Input", systemImage: "slider.horizontal.3")
                Spacer()
                Button {
                    resetDraft()
                } label: {
                    Image(systemName: "arrow.counterclockwise")
                }
                .buttonStyle(.borderless)
                .controlSize(.small)
                .disabled(isRunning)
                .help("Reset input")
                .accessibilityLabel("Reset command input")
            }

            VStack(alignment: .leading, spacing: 4) {
                Text(selectedSpec.title)
                    .font(.title2)
                    .fontWeight(.semibold)
                Text(selectedSpec.summary)
                    .foregroundStyle(.secondary)
            }

            inputControls
                .disabled(isRunning)

            CommandStepHeader(step: 3, title: "Preview", systemImage: "terminal")
            CommandPreviewView(command: preview, onCopy: copyPreview)

            CommandStepHeader(step: 4, title: "Execute", systemImage: "play.fill")
            executionContent
        }
        .frame(maxWidth: 840, alignment: .topLeading)
    }

    @ViewBuilder
    private var inputControls: some View {
        if !selectedSpec.positionalHelp.isEmpty {
            Card {
                VStack(alignment: .leading, spacing: 10) {
                    Text("Arguments")
                        .font(.headline)
                    Text(selectedSpec.positionalHelp)
                        .font(.system(.caption, design: .monospaced))
                        .foregroundStyle(.secondary)
                    TextField("Shell-style arguments", text: $positionalText)
                        .textFieldStyle(.roundedBorder)
                        .accessibilityLabel("Positional arguments")
                }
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
                TextEditor(text: $stdin)
                    .font(.system(.caption, design: .monospaced))
                    .frame(minHeight: 70)
                    .accessibilityLabel("Standard input")
            }
        }
    }

    private var executionContent: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 10) {
                if isRunning {
                    ProgressView()
                        .controlSize(.small)
                    Text("Running \(runningTitle)...")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                        .truncationMode(.middle)
                }

                Spacer(minLength: 8)

                Button {
                    Task { await runSelectedCommand() }
                } label: {
                    Label("Run Command", systemImage: "play.fill")
                }
                .buttonStyle(.borderedProminent)
                .disabled(isRunning)
                .help(isRunning ? "Command is running" : "Run command")
                .accessibilityLabel(isRunning ? "Command is running" : "Run command")
            }

            Text("Output")
                .font(.headline)
            OutputView(
                text: output,
                placeholder: isRunning ? "Command is running..." : "No output yet."
            )
            .frame(minHeight: 240)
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
        let first = categorySpecs.first ?? ContainerCommandCatalog.all.first(where: { $0.category == category })
        if let first {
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
        guard !isRunning else { return }

        let submittedArgs = args
        let submittedStdin = stdin.nilIfBlank
        runningTitle = selectedSpec.title
        output = ""
        isRunning = true
        defer {
            isRunning = false
            runningTitle = ""
        }

        let result = await store.runAction(submittedArgs, timeout: 1_800, stdin: submittedStdin, refreshAfter: true)
        output = result.combinedOutput.nilIfBlank ?? "Command completed with no output."
    }
}

private struct CommandStepHeader: View {
    var step: Int
    var title: String
    var systemImage: String

    var body: some View {
        HStack(spacing: 8) {
            Text("\(step)")
                .font(.caption.monospacedDigit().weight(.semibold))
                .foregroundStyle(Color.accentColor)
                .frame(width: 22, height: 22)
                .background(Color.accentColor.opacity(0.12), in: Circle())
            Label(title, systemImage: systemImage)
                .font(.headline)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Step \(step), \(title)")
    }
}

struct CommandPreviewView: View {
    var command: String
    var onCopy: (() -> Void)? = nil

    var body: some View {
        Card {
            HStack(alignment: .top, spacing: 12) {
                Text(command)
                    .font(.system(.caption, design: .monospaced))
                    .textSelection(.enabled)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity, alignment: .leading)

                if let onCopy {
                    Button(action: onCopy) {
                        Image(systemName: "doc.on.doc")
                    }
                    .buttonStyle(.borderless)
                    .controlSize(.small)
                    .help("Copy command")
                    .accessibilityLabel("Copy command preview")
                }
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
