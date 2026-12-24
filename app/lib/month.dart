// The detail of one month of a budget, shown under the calendar strip
// (budget.dart): each line planned and actual, the transactions, the
// totals, the running balance and the pots. Tapping a line opens it in
// full, tapping a transaction opens it to change or remove.

import 'package:material_ui/material_ui.dart';

import 'look.dart';
import 'src/rust/api.dart';

/// Who paid a transaction or was paid, in words: `Bob → Alice` for a
/// payment between members; `null` for the budget's own money.
String? paidText(BuildContext context, TransactionRow transaction) {
  final (payer, payee) = (transaction.payerName, transaction.payeeName);
  if (payer != null && payee != null) return '$payer → $payee';
  if (payer != null) return context.words.paidByName(payer);
  if (payee != null) return context.words.paidToName(payee);
  return null;
}

class MonthBody extends StatelessWidget {
  const MonthBody({
    super.key,
    required this.view,
    required this.onLine,
    required this.onTransaction,
    required this.onAddPot,
  });

  final MonthView view;
  // Callbacks: what the screen does when something is tapped.
  final void Function(LineRow) onLine;
  final void Function(TransactionRow) onTransaction;
  final VoidCallback onAddPot;

  @override
  Widget build(BuildContext context) {
    final currency = view.currency;
    final heading = Theme.of(context).textTheme.titleMedium;
    // A cell of the tables: an amount, right-aligned.
    DataCell cell(int cents, [Status status = Status.none]) =>
        DataCell(Amount(cents, currency, status: status));
    // A phone: the tables don't fit, so lines and totals are lists.
    final phone = MediaQuery.sizeOf(context).width < 600;
    final small = Theme.of(context).textTheme.bodySmall;
    // A list of records `(label, pick)`: each total's name and the
    // function picking its figure from a set of totals.
    final totals = <(String, int Function(Totals))>[
      (context.words.incomes, (totals) => totals.incomes),
      (context.words.costs, (totals) => totals.costs),
      (context.words.balance, (totals) => totals.balance),
    ];
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
      children: [
        Text(
          context.words.linesHeading(sourceLabel(context, view.source)),
          style: heading,
        ),
        if (phone)
          // One line a row: what happened on the right, coloured if
          // overspent, with what was due under it.
          for (final line in view.lines)
            ListTile(
              contentPadding: EdgeInsets.zero,
              onTap: () => onLine(line),
              leading: Icon(
                line.income ? Icons.south_west : Icons.north_east,
                size: 20,
              ),
              title: Row(
                children: [
                  Flexible(
                    child: Text(line.name, overflow: TextOverflow.ellipsis),
                  ),
                  if (line.reflected)
                    const Padding(
                      padding: EdgeInsets.only(left: 6),
                      child: Icon(Icons.link, size: 16),
                    ),
                ],
              ),
              subtitle: Text(
                [
                  if (line.category.isNotEmpty) line.category,
                  if (line.endsOn != null)
                    context.words.until(dateText(line.endsOn!)),
                ].join(' · '),
              ),
              trailing: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Amount(line.actual, currency, status: line.status),
                  Text(
                    '${context.words.due} ${money(line.due, currency)}',
                    style: small,
                  ),
                ],
              ),
            )
        else
          // Wider than a phone: scrolls sideways.
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: DataTable(
              showCheckboxColumn: false,
              columns: [
                DataColumn(label: Text(context.words.line)),
                DataColumn(label: Text(context.words.due), numeric: true),
                DataColumn(label: Text(context.words.smoothed), numeric: true),
                DataColumn(label: Text(context.words.actual), numeric: true),
              ],
              rows: [
                for (final line in view.lines)
                  DataRow(
                    // Tapping the row opens what can be done to the line.
                    onSelectChanged: (_) => onLine(line),
                    cells: [
                      DataCell(
                        Row(
                          children: [
                            Icon(
                              line.income ? Icons.south_west : Icons.north_east,
                              size: 16,
                            ),
                            const SizedBox(width: 6),
                            Text('${line.name} (${line.category})'),
                            // A line of another budget, paid from this one.
                            if (line.reflected)
                              Tooltip(
                                message: context.words.fromOther,
                                child: const Padding(
                                  padding: EdgeInsets.only(left: 6),
                                  child: Icon(Icons.link, size: 16),
                                ),
                              ),
                            if (line.endsOn != null)
                              Text(
                                '  ${context.words.until(dateText(line.endsOn!))}',
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                          ],
                        ),
                      ),
                      cell(line.due),
                      cell(line.smoothed),
                      cell(line.actual, line.status),
                    ],
                  ),
              ],
            ),
          ),
        SizedBox(height: 16),
        Text(context.words.totals, style: heading),
        if (phone)
          // Each total: its forecast on the right, the other figures under
          // its name.
          for (final (label, pick) in totals)
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(label),
              subtitle: Text(
                '${context.words.due} ${money(pick(view.due), currency)} · '
                '${context.words.smoothed} ${money(pick(view.smoothed), currency)} · '
                '${context.words.actual} ${money(pick(view.actual), currency)}',
              ),
              trailing: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Amount(pick(view.forecast), currency),
                  Text(context.words.forecast, style: small),
                ],
              ),
            )
        else
          // Wider than a phone: scrolls sideways.
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: DataTable(
              columns: [
                DataColumn(label: Text('')),
                DataColumn(label: Text(context.words.due), numeric: true),
                DataColumn(label: Text(context.words.smoothed), numeric: true),
                DataColumn(label: Text(context.words.actual), numeric: true),
                DataColumn(label: Text(context.words.forecast), numeric: true),
              ],
              rows: [
                for (final (label, pick) in totals)
                  DataRow(
                    cells: [
                      DataCell(Text(label)),
                      cell(pick(view.due)),
                      cell(pick(view.smoothed)),
                      cell(
                        pick(view.actual),
                        label == context.words.costs
                            ? view.status
                            : Status.none,
                      ),
                      cell(pick(view.forecast)),
                    ],
                  ),
              ],
            ),
          ),
        ListTile(
          title: Text(context.words.runningAtEnd),
          trailing: Amount(view.running, currency),
        ),
        if (view.transactions.isNotEmpty) ...[
          const SizedBox(height: 16),
          Text(context.words.transactions, style: heading),
          for (final transaction in view.transactions)
            ListTile(
              dense: true,
              onTap: () => onTransaction(transaction),
              leading: Text(dateText(transaction.date)),
              title: Text(
                [
                  transaction.category,
                  ?transaction.line,
                  if (transaction.note.isNotEmpty) transaction.note,
                  ?paidText(context, transaction),
                ].join(' · '),
              ),
              subtitle: transaction.reflected
                  ? Text(context.words.fromOther)
                  : null,
              trailing: Amount(
                transaction.income ? transaction.amount : -transaction.amount,
                currency,
              ),
            ),
        ],
        const SizedBox(height: 16),
        Row(
          children: [
            Text(context.words.pots, style: heading),
            const Spacer(),
            TextButton.icon(
              onPressed: onAddPot,
              icon: const Icon(Icons.savings),
              label: Text(context.words.addPot),
            ),
          ],
        ),
        for (final pot in view.pots)
          ListTile(
            dense: true,
            title: Text(pot.name),
            subtitle: pot.goal == null
                ? null
                : Text(
                    'goal ${money(pot.goal!, currency)}'
                    '${pot.goalBy == null ? '' : ' by ${pot.goalBy}'}',
                  ),
            trailing: Amount(pot.balance, currency),
          ),
      ],
    );
  }
}
