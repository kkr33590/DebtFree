import SwiftUI
import SwiftData
import UniformTypeIdentifiers

// MARK: - Backup file format

struct BackupFile: Codable {
    var version: Int = 1
    var exportedAt: Date
    var loans: [LoanDTO]
    var entries: [EntryDTO]
}

struct LoanDTO: Codable {
    var id: UUID
    var name: String
    var lender: String
    var typeRaw: String
    var principal: Double
    var balance: Double
    var emi: Double
    var interestRate: Double
    var dueDay: Int
    var nextDueDate: Date
    var isClosed: Bool
    var createdAt: Date
    var lastPaidDate: Date?
    var creditLimit: Double

    init(_ l: Loan) {
        id = l.id
        name = l.name
        lender = l.lender
        typeRaw = l.typeRaw
        principal = l.principal
        balance = l.balance
        emi = l.emi
        interestRate = l.interestRate
        dueDay = l.dueDay
        nextDueDate = l.nextDueDate
        isClosed = l.isClosed
        createdAt = l.createdAt
        lastPaidDate = l.lastPaidDate
        creditLimit = l.creditLimit
    }
}

struct EntryDTO: Codable {
    var id: UUID
    var person: String
    var amount: Double
    var isLent: Bool
    var note: String
    var date: Date
    var dueDate: Date?
    var isSettled: Bool
    var settledDate: Date?

    init(_ e: MoneyEntry) {
        id = e.id
        person = e.person
        amount = e.amount
        isLent = e.isLent
        note = e.note
        date = e.date
        dueDate = e.dueDate
        isSettled = e.isSettled
        settledDate = e.settledDate
    }
}

// MARK: - Shareable file

struct BackupDocument: Transferable {
    let data: Data
    let fileName: String

    static var transferRepresentation: some TransferRepresentation {
        FileRepresentation(exportedContentType: .json) { doc in
            let url = FileManager.default.temporaryDirectory
                .appendingPathComponent(doc.fileName)
            try doc.data.write(to: url)
            return SentTransferredFile(url)
        }
    }
}

// MARK: - Screen

struct BackupView: View {
    @Environment(\.modelContext) private var context
    @Query private var loans: [Loan]
    @Query private var entries: [MoneyEntry]

    @State private var showImporter = false
    @State private var pending: BackupFile?
    @State private var showRestoreConfirm = false
    @State private var message: String?

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 10) {
                Text("Backup")
                    .font(.appSize(26, .light, rounded: true))
                    .foregroundStyle(Theme.ink)
                Text("Save a copy of everything in this app, or restore it later.")
                    .font(.app(.footnote))
                    .foregroundStyle(Theme.muted)

                actions
                tips
            }
            .padding(.horizontal, 14)
            .padding(.top, 4)
            .padding(.bottom, 16)
        }
        .background(Theme.background)
        .fileImporter(isPresented: $showImporter,
                      allowedContentTypes: [.json],
                      allowsMultipleSelection: false) { result in
            handleImport(result)
        }
        .confirmationDialog("Replace all current data with this backup?",
                            isPresented: $showRestoreConfirm,
                            titleVisibility: .visible) {
            Button("Replace data", role: .destructive) {
                if let file = pending { restore(file) }
                pending = nil
            }
            Button("Cancel", role: .cancel) { pending = nil }
        }
        .alert("Backup",
               isPresented: Binding(get: { message != nil },
                                    set: { if !$0 { message = nil } })) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(message ?? "")
        }
    }

    private var actions: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("\(loans.count) loans, cards and chitties · \(entries.count) lent/borrowed entries")
                .font(.app(.subheadline))
                .foregroundStyle(Theme.muted)

            ShareLink(item: makeDocument(),
                      preview: SharePreview("Debt-Free backup")) {
                Label("Export backup", systemImage: "square.and.arrow.up")
                    .font(.app(.headline))
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 10)
                    .background(Theme.brand,
                                in: RoundedRectangle(cornerRadius: 11, style: .continuous))
            }

            Button {
                showImporter = true
            } label: {
                Label("Restore from backup", systemImage: "square.and.arrow.down")
                    .font(.app(.headline))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 8)
            }
            .buttonStyle(SoftButtonStyle())
        }
        .cardStyle()
        .foregroundStyle(Theme.ink)
    }

    private var tips: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Good to know").font(.app(.headline))
            Text("• Save the file in Files or iCloud Drive.")
            Text("• Make a backup before you install a new version of the app. Reinstalling a sideloaded app can erase its data.")
            Text("• The file holds your money details, so share it only with people you trust.")
        }
        .font(.app(.subheadline))
        .foregroundStyle(Theme.muted)
        .cardStyle()
    }

    // MARK: Export

    private func makeDocument() -> BackupDocument {
        let file = BackupFile(exportedAt: Date(),
                              loans: loans.map { LoanDTO($0) },
                              entries: entries.map { EntryDTO($0) })
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        let data = (try? encoder.encode(file)) ?? Data()

        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.dateFormat = "yyyy-MM-dd"
        return BackupDocument(data: data, fileName: "DebtFree-backup-\(f.string(from: Date())).json")
    }

    // MARK: Import

    private func handleImport(_ result: Result<[URL], Error>) {
        switch result {
        case .failure(let error):
            message = "Could not open the file: \(error.localizedDescription)"
        case .success(let urls):
            guard let url = urls.first else { return }
            let access = url.startAccessingSecurityScopedResource()
            defer { if access { url.stopAccessingSecurityScopedResource() } }
            do {
                let data = try Data(contentsOf: url)
                let decoder = JSONDecoder()
                decoder.dateDecodingStrategy = .iso8601
                pending = try decoder.decode(BackupFile.self, from: data)
                showRestoreConfirm = true
            } catch {
                message = "This file is not a valid Debt-Free backup."
            }
        }
    }

    private func restore(_ file: BackupFile) {
        for l in loans { context.delete(l) }
        for e in entries { context.delete(e) }

        for d in file.loans {
            let loan = Loan(name: d.name,
                            lender: d.lender,
                            type: LoanType(rawValue: d.typeRaw) ?? .other,
                            principal: d.principal,
                            balance: d.balance,
                            emi: d.emi,
                            interestRate: d.interestRate,
                            dueDay: d.dueDay)
            loan.id = d.id
            loan.nextDueDate = d.nextDueDate
            loan.isClosed = d.isClosed
            loan.createdAt = d.createdAt
            loan.lastPaidDate = d.lastPaidDate
            loan.creditLimit = d.creditLimit
            context.insert(loan)
        }

        for d in file.entries {
            let entry = MoneyEntry(person: d.person,
                                   amount: d.amount,
                                   isLent: d.isLent,
                                   note: d.note,
                                   dueDate: d.dueDate)
            entry.id = d.id
            entry.date = d.date
            entry.isSettled = d.isSettled
            entry.settledDate = d.settledDate
            context.insert(entry)
        }

        try? context.save()
        message = "Restored \(file.loans.count) loans and \(file.entries.count) entries."
    }
}