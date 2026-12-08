import SwiftUI
import SwiftData

struct LentBorrowedView: View {
    @Query(sort: \MoneyEntry.date, order: .reverse) private var entries: [MoneyEntry]
    @State private var showAdd = false

    private var open: [MoneyEntry] { entries.filter { !$0.isSettled } }
    private var settled: [MoneyEntry] { entries.filter { $0.isSettled } }

    private var othersOweYou: Double {
        open.filter { $0.isLent }.reduce(0) { $0 + $1.amount }
    }

    private var youOweOthers: Double {
        open.filter { !$0.isLent }.reduce(0) { $0 + $1.amount }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 10) {
                Text("Lent & Borrowed")
                    .font(.appSize(26, .light, rounded: true))
                    .foregroundStyle(Theme.ink)
                Text("Money between you and friends or family.")
                    .font(.app(.footnote))
                    .foregroundStyle(Theme.muted)
                summary
                listCard
            }
            .padding(.horizontal, 14)
            .padding(.top, 4)
            .padding(.bottom, 16)
        }
        .background(Theme.background)
        .sheet(isPresented: $showAdd) { AddMoneyEntryView() }
    }

    private var summary: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Others owe you").foregroundStyle(Theme.muted)
                Spacer()
                Text(Money.format(othersOweYou))
                    .font(.app(.title3, .semibold))
                    .foregroundStyle(Theme.brand)
            }
            Divider()
            HStack {
                Text("You owe others").foregroundStyle(Theme.muted)
                Spacer()
                Text(Money.format(youOweOthers))
                    .font(.app(.title3, .semibold))
                    .foregroundStyle(Color.red)
            }
        }
        .cardStyle()
        .foregroundStyle(Theme.ink)
    }

    private var listCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("People").font(.app(.title3, .medium))
                Spacer()
                Button { showAdd = true } label: {
                    Text("+ Add entry")
                        .font(.app(.subheadline, .medium))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                        .background(Theme.brand,
                                    in: RoundedRectangle(cornerRadius: 11, style: .continuous))
                }
            }

            if entries.isEmpty {
                Text("Nothing here yet. Tap the green button to add one.")
                    .font(.app(.footnote))
                    .foregroundStyle(Theme.muted)
            }

            if !open.isEmpty {
                VStack(spacing: 0) {
                    ForEach(open) { entry in
                        EntryRow(entry: entry)
                        if entry.id != open.last?.id { Divider() }
                    }
                }
            }

            if !settled.isEmpty {
                Text("Settled")
                    .font(.app(.subheadline))
                    .foregroundStyle(Theme.muted)
                    .padding(.top, 4)
                VStack(spacing: 0) {
                    ForEach(settled) { entry in
                        EntryRow(entry: entry)
                        if entry.id != settled.last?.id { Divider() }
                    }
                }
            }
        }
        .cardStyle()
        .foregroundStyle(Theme.ink)
    }
}

private struct EntryRow: View {
    @Environment(\.modelContext) private var context
    let entry: MoneyEntry

    private var isOverdue: Bool {
        guard let due = entry.dueDate, !entry.isSettled else { return false }
        return due < Calendar.current.startOfDay(for: Date())
    }

    var body: some View {
        HStack(spacing: 10) {
            VStack(alignment: .leading, spacing: 4) {
                Group {
                    if entry.isLent {
                        Text("Collect from \(entry.person)")
                    } else {
                        Text("Pay to \(entry.person)")
                    }
                }
                .font(.app(.headline, .regular))
                .lineLimit(1)

                HStack(spacing: 6) {
                    Chip(text: entry.isLent ? String(localized: "I lent") : String(localized: "I borrowed"),
                         color: entry.isLent ? Theme.purple : Theme.orange)
                    if let due = entry.dueDate, !entry.isSettled {
                        Text("Due \(due.formatted(.dateTime.day().month(.abbreviated)))")
                            .font(.app(.caption))
                            .foregroundStyle(isOverdue ? Color.red : Theme.muted)
                    }
                }
                if !entry.note.isEmpty {
                    Text(entry.note)
                        .font(.app(.caption))
                        .foregroundStyle(Theme.muted)
                        .lineLimit(1)
                }
            }

            Spacer(minLength: 4)

            VStack(alignment: .trailing, spacing: 4) {
                Text(Money.format(entry.amount))
                    .font(.app(.subheadline, .medium))
                Button(entry.isSettled ? String(localized: "Undo") : String(localized: "Mark settled")) {
                    entry.isSettled.toggle()
                    entry.settledDate = entry.isSettled ? Date() : nil
                }
                .buttonStyle(SoftButtonStyle())
            }
        }
        .padding(.vertical, 6)
        .opacity(entry.isSettled ? 0.6 : 1)
        .contextMenu {
            Button("Delete", role: .destructive) { context.delete(entry) }
        }
    }
}

struct AddMoneyEntryView: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss

    @State private var isLent = true
    @State private var person = ""
    @State private var amount = ""
    @State private var note = ""
    @State private var hasDue = false
    @State private var dueDate = Date()

    private var isValid: Bool {
        !person.trimmingCharacters(in: .whitespaces).isEmpty && (Double(amount) ?? 0) > 0
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Picker("Type", selection: $isLent) {
                        Text("I lent").tag(true)
                        Text("I borrowed").tag(false)
                    }
                    .pickerStyle(.segmented)
                }
                Section("Details") {
                    TextField(isLent ? String(localized: "Who owes you?")
                                     : String(localized: "Who did you borrow from?"),
                              text: $person)
                    TextField("Amount (₹)", text: $amount).keyboardType(.decimalPad)
                    TextField("Note (optional)", text: $note)
                }
                Section("Due date") {
                    Toggle("Set a due date", isOn: $hasDue)
                    if hasDue {
                        DatePicker("Due on", selection: $dueDate, displayedComponents: .date)
                    }
                }
            }
            .navigationTitle("Add Entry")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save", action: save).disabled(!isValid)
                }
            }
        }
    }

    private func save() {
        let entry = MoneyEntry(
            person: person.trimmingCharacters(in: .whitespaces),
            amount: Double(amount) ?? 0,
            isLent: isLent,
            note: note.trimmingCharacters(in: .whitespaces),
            dueDate: hasDue ? dueDate : nil
        )
        context.insert(entry)
        dismiss()
    }
}