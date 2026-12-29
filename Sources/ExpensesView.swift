import SwiftUI

private let categories = ["Продукты", "Транспорт", "Дом", "Кафе", "Развлечения", "Другое"]

private func money(_ x: Double) -> String {
    String(format: x == x.rounded() ? "%.0f" : "%.2f", x)
}

struct ExpensesView: View {
    @EnvironmentObject var store: Store
    @State private var adding = false
    @AppStorage("budget") private var budget = ""

    private var month: [Expense] {
        store.expenses
            .filter { Calendar.current.isDate($0.date, equalTo: Date(), toGranularity: .month) }
            .sorted { $0.date > $1.date }
    }

    var body: some View {
        NavigationView {
            List {
                Group {
                    let total = month.reduce(0) { $0 + $1.amount }
                    Section(header: Text("Бюджет на месяц")) {
                    TextField("Лимит", text: $budget).keyboardType(.decimalPad)
                    if let limit = Double(budget.replacingOccurrences(of: ",", with: ".")), limit > 0 {
                        Bar(title: total > limit ? "Перерасход" : "Осталось",
                            value: total / limit, text: money(abs(limit - total)))
                    }
                }
                Section(header: Text("Этот месяц: \(money(total))")) {
                        ForEach(categories, id: \.self) { category in
                            let sum = month.filter { $0.category == category }.reduce(0) { $0 + $1.amount }
                            if sum > 0 {
                                Bar(title: category, value: sum / total, text: money(sum))
                            }
                        }
                    }
                    Section(header: Text("Записи")) {
                        ForEach(month) { item in
                            HStack {
                                VStack(alignment: .leading) {
                                    Text(item.note.isEmpty ? item.category : item.note)
                                    Text(item.date, format: .dateTime.day().month())
                                        .font(.caption).foregroundColor(.secondary)
                                }
                                Spacer()
                                Text(money(item.amount))
                            }
                            .swipeActions {
                                Button("Удалить", role: .destructive) {
                                    store.expenses.removeAll { $0.id == item.id }
                                }
                            }
                        }
                    }
                }
                .listRowBackground(GlassRow())
            }
            .glassScreen()
            .navigationTitle("Расходы")
            .toolbar {
                Button { adding = true } label: { Image(systemName: "plus") }
            }
            .sheet(isPresented: $adding) { ExpenseEditor() }
        }
        .navigationViewStyle(.stack)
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
                .listRowBackground(GlassRow())
            }
            .glassScreen()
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
