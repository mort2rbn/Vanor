import SwiftUI

private let categories = ["Продукты", "Транспорт", "Дом", "Кафе", "Развлечения", "Другое"]

private func money(_ x: Double) -> String {
    let f = NumberFormatter()
    f.locale = Locale(identifier: "ru_RU")
    f.numberStyle = .decimal
    f.maximumFractionDigits = 2
    return (f.string(from: NSNumber(value: x)) ?? "0") + " ₽"
}

private let icons = ["Продукты": "cart", "Транспорт": "bus", "Дом": "house",
                     "Кафе": "cup.and.saucer", "Развлечения": "gamecontroller", "Другое": "ellipsis"]

private struct Icon: View {
    let category: String
    let radius: CGFloat

    var body: some View {
        Image(systemName: icons[category] ?? "ellipsis")
            .frame(width: 40, height: 40)
            .background(RoundedRectangle(cornerRadius: radius).fill(Color(.systemGray6)))
    }
}

private struct Line: View {
    let value: Double
    let height: CGFloat
    var color = Color.blue

    var body: some View {
        GeometryReader { geo in
            ZStack(alignment: .leading) {
                Capsule().fill(Color(.systemGray5))
                Capsule().fill(color).frame(width: geo.size.width * CGFloat(min(max(value, 0), 1)))
            }
        }
        .frame(height: height)
    }
}

struct ExpensesView: View {
    @EnvironmentObject var store: Store
    @State private var adding = false
    @State private var editingLimit = false
    @AppStorage("budget") private var budget = ""

    private var month: [Expense] {
        store.expenses
            .filter { Calendar.current.isDate($0.date, equalTo: Date(), toGranularity: .month) }
            .sorted { $0.date > $1.date }
    }

    var body: some View {
        NavigationView {
            List {
                let total = month.reduce(0) { $0 + $1.amount }
                let limit = Double(budget.replacingOccurrences(of: ",", with: ".")) ?? 0
                Section {
                    Button { editingLimit = true } label: {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("БЮДЖЕТ НА МЕСЯЦ").font(.footnote).foregroundColor(.secondary)
                            Text(money(total)).font(.system(size: 34, weight: .bold)).foregroundColor(.primary)
                            Line(value: limit > 0 ? total / limit : 0, height: 10,
                                 color: limit > 0 && total > limit ? .red : .blue)
                            Text(limit > 0 ? "Потрачено • Лимит \(money(limit))" : "Нажмите, чтобы задать лимит")
                                .font(.footnote).foregroundColor(.secondary)
                        }
                        .padding(.vertical, 8)
                    }
                }
                if !month.isEmpty {
                    Section(header: Text("Категории")) {
                        ForEach(categories, id: \.self) { category in
                            let sum = month.filter { $0.category == category }.reduce(0) { $0 + $1.amount }
                            if sum > 0 {
                                HStack(spacing: 12) {
                                    Icon(category: category, radius: 20)
                                    VStack(spacing: 8) {
                                        HStack {
                                            Text(category)
                                            Spacer()
                                            Text(money(sum)).bold()
                                        }
                                        Line(value: sum / total, height: 4)
                                    }
                                }
                                .padding(.vertical, 4)
                            }
                        }
                    }
                    Section(header: Text("Последние записи")) {
                        ForEach(month) { item in
                            HStack(spacing: 10) {
                                Icon(category: item.category, radius: 10)
                                Text(item.note.isEmpty ? item.category : item.note).lineLimit(1)
                                Text(item.date, format: .dateTime.day().month())
                                    .font(.caption).foregroundColor(.secondary)
                                    .padding(.horizontal, 6).padding(.vertical, 3)
                                    .background(RoundedRectangle(cornerRadius: 6).fill(Color(.systemGray6)))
                                Spacer()
                                Text(money(item.amount)).bold()
                            }
                            .contextMenu {
                                Button("Удалить", role: .destructive) {
                                    smoothly { store.expenses.removeAll { $0.id == item.id } }
                                }
                            }
                        }
                    }
                }
            }
            .navigationTitle("Расходы")
            .toolbar {
                Button { adding = true } label: { Image(systemName: "plus") }
            }
            .sheet(isPresented: $adding) { ExpenseEditor() }
            .background(EmptyView().sheet(isPresented: $editingLimit) { LimitEditor() })
        }
        .navigationViewStyle(.stack)
    }
}

struct LimitEditor: View {
    @Environment(\.dismiss) private var dismiss
    @AppStorage("budget") private var budget = ""

    var body: some View {
        NavigationView {
            Form {
                TextField("Лимит на месяц, ₽", text: $budget).keyboardType(.decimalPad)
            }
            .navigationTitle("Бюджет")
            .toolbar {
                Button("Готово") { dismiss() }
            }
        }
    }
}

struct ExpenseEditor: View {
    @EnvironmentObject var store: Store
    @Environment(\.dismiss) private var dismiss
    @State private var amount = ""
    @State private var category = categories[0]
    @State private var note = ""
    @State private var date = Date()

    private var value: Double? { Double(amount.replacingOccurrences(of: ",", with: ".")) }

    var body: some View {
        NavigationView {
            Form {
                Group {
                    TextField("Сумма", text: $amount).keyboardType(.decimalPad)
                    Picker("Категория", selection: $category) {
                        ForEach(categories, id: \.self) { Text($0) }
                    }
                    TextField("Комментарий", text: $note)
                    DatePicker("Дата", selection: $date, displayedComponents: .date)
                }
            }
            .navigationTitle("Расход")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Отмена") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Готово") {
                        store.expenses.append(Expense(amount: value ?? 0, category: category, note: note, date: date))
                        dismiss()
                    }
                    .disabled((value ?? 0) <= 0)
                }
            }
        }
    }
}
