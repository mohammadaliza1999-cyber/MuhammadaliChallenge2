//
//  ContentView.swift
//  REMINDER1
//
//  Created by Muhammad Ali Raza on 11/11/25.
//

import SwiftUI
import Combine

final class ReminderStore: ObservableObject {
    @Published var reminders: [ReminderModel] = []
    @Published var lists: [ReminderListModel] = []

    var countToday: Int {
        // Example computed property
        reminders.filter { Calendar.current.isDateInToday($0.dueDate) && !$0.isCompleted }.count
    }
    var countScheduled: Int {
        reminders.filter { $0.dueDate > Date() && !$0.isCompleted }.count
    }
    var countAll: Int {
        reminders.count
    }
    var countCompleted: Int {
        reminders.filter { $0.isCompleted }.count
    }

    init() {
        // Sample data or load from persistence
        lists = [
            ReminderListModel(name: "Reminders", color: .blue, icon: "list.bullet")
        ]
    }

    // Lists CRUD
    func addList(name: String, color: Color = .blue, icon: String = "list.bullet") {
        let new = ReminderListModel(name: name, color: color, icon: icon)
        lists.append(new)
    }

    func activeCount(for list: ReminderListModel) -> Int {
        reminders.filter { $0.listID == list.id && !$0.isCompleted }.count
    }
}

struct ReminderModel: Identifiable {
    let id = UUID()
    var listID: UUID
    var dueDate: Date
    var isCompleted: Bool
    var title: String
}

struct ReminderListModel: Identifiable {
    let id = UUID()
    var name: String
    var color: Color
    var icon: String
}

struct ContentView: View {
    @StateObject private var store = ReminderStore()

    @State private var searchText: String = ""
    @State private var isShowingSearch: Bool = false
    @State private var isShowingAdd: Bool = false
    @State private var isShowingAddList: Bool = false
    @State private var isEditing: Bool = false
    @State private var showCopiedAlert: Bool = false
    @State private var showUpdatedAlert: Bool = false
    @State private var newListName: String = ""

    var body: some View {
        NavigationStack {
            ZStack(alignment: .bottomTrailing) {
                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 20) {
                        TopControls(
                            onSearch: { isShowingSearch = true },
                            onEdit: { isEditing.toggle() },
                            onCopy: {
                                #if canImport(UIKit)
                                UIPasteboard.general.string = "Summary: Today \(store.countToday), Scheduled \(store.countScheduled), All \(store.countAll), Completed \(store.countCompleted)"
                                #endif
                                showCopiedAlert = true
                            }
                        )

                        SummaryTiles(store: store,
                                     countToday: store.countToday,
                                     countScheduled: store.countScheduled,
                                     countAll: store.countAll,
                                     countCompleted: store.countCompleted)

                        MyListsSection(onUpdate: { showUpdatedAlert = true })

                        // Lists grid
                        LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                            ForEach(store.lists) { list in
                                NavigationLink(destination: RemindersListDetailView(list: list, store: store)) {
                                    ListTileCard(list: list, count: store.activeCount(for: list))
                                }
                                .buttonStyle(.plain)
                            }
                        }
                        .padding(.horizontal)

                        Spacer(minLength: 60)
                    }
                    .padding(.top, 8)
                }
                .background(Color(.systemGroupedBackground).ignoresSafeArea())

                FloatingAddMenu(onNewReminder: { isShowingAdd = true }, onNewList: { isShowingAddList = true })
                    .padding(.trailing, 20)
                    .padding(.bottom, 24)
            }
            .navigationTitle("")
            .navigationBarHidden(true)
        }
        .sheet(isPresented: $isShowingSearch) {
            SearchSheet()
        }
        .sheet(isPresented: $isShowingAdd) {
            AddReminderSheet()
        }
        .sheet(isPresented: $isShowingAddList) {
            AddListSheet(store: store)
        }
        .alert("Copied", isPresented: $showCopiedAlert) {
            Button("OK", role: .cancel) {}
        } message: {
            Text("Summary copied to clipboard.")
        }
        .alert("Updated", isPresented: $showUpdatedAlert) {
            Button("OK", role: .cancel) {}
        } message: {
            Text("Lists have been refreshed.")
        }
    }
}

// MARK: - Top Controls (Search + Edit)

private struct TopControls: View {
    var onSearch: () -> Void
    var onEdit: () -> Void
    var onCopy: () -> Void

    var body: some View {
        HStack(spacing: 12) {
            Button(action: onSearch) {
                HStack(spacing: 8) {
                    Image(systemName: "magnifyingglass")
                        .font(.headline)
                    Text("Search")
                        .font(.headline)
                }
                .padding(.vertical, 10)
                .padding(.horizontal, 14)
                .background(.regularMaterial)
                .clipShape(Capsule())
            }
            .buttonStyle(.plain)

            Button(action: onCopy) {
                HStack(spacing: 8) {
                    Image(systemName: "rectangle.on.rectangle.angled")
                        .font(.headline)
                }
                .padding(.vertical, 10)
                .padding(.horizontal, 12)
                .background(.regularMaterial)
                .clipShape(Capsule())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Copy summary")

            Spacer()

            Button(action: onEdit) {
                Text("Edit")
                    .font(.headline)
                    .padding(.vertical, 10)
                    .padding(.horizontal, 16)
                    .background(.regularMaterial)
                    .clipShape(Capsule())
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal)
    }
}

// MARK: - Summary Tiles Grid

private struct SummaryTiles: View {
    @ObservedObject var store: ReminderStore
    let countToday: Int
    let countScheduled: Int
    let countAll: Int
    let countCompleted: Int

    var body: some View {
        LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)], spacing: 12) {
            NavigationLink(destination: TodayDetailView()) {
                SummaryTile(title: "Today", count: countToday, icon: "calendar", color: Color.blue)
            }
            .buttonStyle(.plain)

            NavigationLink(destination: ScheduledDetailView(store: store)) {
                SummaryTile(title: "Scheduled", count: countScheduled, icon: "calendar", color: Color.red)
            }
            .buttonStyle(.plain)

            NavigationLink(destination: AllDetailView(store: store)) {
                SummaryTile(title: "All", count: countAll, icon: "tray.fill", color: Color(.systemGray))
            }
            .buttonStyle(.plain)

            NavigationLink(destination: CompletedDetailView(store: store)) {
                SummaryTile(title: "Completed", count: countCompleted, icon: "checkmark", color: Color(.systemGray3))
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal)
    }
}

private struct SummaryTile: View {
    let title: String
    let count: Int
    let icon: String
    let color: Color

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(color.gradient)

            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    Image(systemName: icon)
                        .font(.title3)
                        .foregroundStyle(.white.opacity(0.9))
                    Spacer()
                    Text("\(count)")
                        .font(.headline)
                        .bold()
                        .foregroundStyle(.white)
                        .padding(.trailing, 4)
                }
                Spacer(minLength: 0)
                Text(title)
                    .font(.headline)
                    .foregroundStyle(.white)
            }
            .padding(16)
        }
        .frame(height: 110)
    }
}

private struct ListTileCard: View {
    let list: ReminderListModel
    let count: Int
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                ZStack {
                    Circle().fill(list.color).frame(width: 28, height: 28)
                    Image(systemName: list.icon).foregroundStyle(.white).font(.footnote)
                }
                Text(list.name).font(.headline).lineLimit(1)
                Spacer()
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(.thinMaterial)
                .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).strokeBorder(Color.secondary.opacity(0.15)))
        )
        .shadow(color: Color.black.opacity(0.05), radius: 6, x: 0, y: 3)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(list.name)")
    }
}

// MARK: - My Lists Section Header

private struct MyListsSection: View {
    var onUpdate: () -> Void = {}
    var body: some View {
        HStack(alignment: .center) {
            Text("My Lists")
                .font(.title2.bold())
                .foregroundStyle(.primary)
            Spacer()
            Button(action: onUpdate) {
                Text("UPDATE")
                    .font(.caption.bold())
                    .foregroundStyle(.white)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background(Capsule().fill(Color.blue))
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Update lists")
        }
        .padding(.horizontal)
    }
}

// MARK: - Single List Row (rounded card)

private struct ListRow: View {
    var body: some View {
        HStack(spacing: 12) {
            ZStack {
                Circle()
                    .fill(Color.blue)
                    .frame(width: 34, height: 34)
                Image(systemName: "list.bullet")
                    .foregroundStyle(.white)
                    .font(.subheadline)
            }

            Text("Reminders")
                .font(.headline)
                .foregroundStyle(.primary)

            Spacer()

            Image(systemName: "chevron.right")
                .font(.subheadline)
                .foregroundStyle(.tertiary)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 14)
        .background(
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .fill(.white)
                .shadow(color: Color.black.opacity(0.06), radius: 8, x: 0, y: 4)
        )
    }
}

// MARK: - Floating Add Menu

private struct FloatingAddMenu: View {
    var onNewReminder: () -> Void
    var onNewList: () -> Void
    var body: some View {
        Menu {
            Button {
                onNewReminder()
            } label: {
                Label("New Reminder", systemImage: "plus")
            }
            Button {
                onNewList()
            } label: {
                Label("New List", systemImage: "text.badge.plus")
            }
        } label: {
            Image(systemName: "plus")
                .font(.title2.bold())
                .foregroundStyle(.white)
                .frame(width: 56, height: 56)
                .background(
                    Circle()
                        .fill(Color.blue)
                        .shadow(color: Color.blue.opacity(0.3), radius: 12, x: 0, y: 6)
                )
        }
        .menuStyle(.automatic)
        .accessibilityLabel("Add")
    }
}

// MARK: - Detail Screens

private struct TodayDetailView: View {
    private var todayString: String {
        let df = DateFormatter()
        df.dateFormat = "EEEE, MMM d"
        return df.string(from: Date())
    }
    var body: some View {
        List {
            Section(header: Text(todayString)) {
                Text("No reminders for today.")
            }
        }
        .navigationTitle("Today")
    }
}

private struct ScheduledDetailView: View {
    @ObservedObject var store: ReminderStore
    @State private var selectedDate: Date = Date()
    var body: some View {
        List {
            Section {
                DatePicker("", selection: $selectedDate, displayedComponents: [.date])
                    .datePickerStyle(.graphical)
                    .labelsHidden()
            }
            Section("Scheduled") {
                Text("No scheduled reminders.")
            }
        }
        .navigationTitle("Scheduled")
    }
}

private struct AllDetailView: View {
    @ObservedObject var store: ReminderStore
    var body: some View {
        List {
            Section("All") {
                Text("No reminders yet.")
            }
        }
        .navigationTitle("All")
    }
}

private struct CompletedDetailView: View {
    @ObservedObject var store: ReminderStore
    var body: some View {
        List {
            Section("Completed") {
                Text("No completed reminders.")
            }
        }
        .navigationTitle("Completed")
    }
}

private struct RemindersListDetailView: View {
    let list: ReminderListModel
    @ObservedObject var store: ReminderStore

    var body: some View {
        List {
            Section(list.name) {
                Text("Your list is empty.")
            }
        }
        .navigationTitle(list.name)
    }
}

// MARK: - Sheets

private struct SearchSheet: View {
    @Environment(\.dismiss) private var dismiss
    @State private var query: String = ""
    var body: some View {
        NavigationStack {
            List {
                Section("Search") {
                    TextField("Search reminders", text: $query)
                        .textFieldStyle(.roundedBorder)
                }
            }
            .navigationTitle("Search")
            .toolbar { ToolbarItem(placement: .topBarTrailing) { Button("Done") { dismiss() } } }
        }
    }
}

private struct AddReminderSheet: View {
    @Environment(\.dismiss) private var dismiss
    @State private var title: String = ""
    @State private var notes: String = ""
    var body: some View {
        NavigationStack {
            Form {
                Section(header: Text("Title")) {
                    TextField("New Reminder", text: $title)
                }
                Section(header: Text("Notes")) {
                    TextField("Optional notes", text: $notes)
                }
            }
            .navigationTitle("New Reminder")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) { Button("Add") { dismiss() } }
            }
        }
    }
}

private struct AddListSheet: View {
    @Environment(\.dismiss) private var dismiss
    @ObservedObject var store: ReminderStore
    @State private var name: String = ""
    @State private var color: Color = .blue
    @State private var icon: String = "list.bullet"

    var body: some View {
        NavigationStack {
            Form {
                Section("Name") { TextField("List name", text: $name) }
                Section("Appearance") {
                    ColorPicker("Color", selection: $color)
                    TextField("SF Symbol", text: $icon)
                }
            }
            .navigationTitle("New List")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Add") {
                        store.addList(name: name.isEmpty ? "List" : name, color: color, icon: icon.isEmpty ? "list.bullet" : icon)
                        dismiss()
                    }.disabled(name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
        }
    }
}

#Preview {
    ContentView()
}

