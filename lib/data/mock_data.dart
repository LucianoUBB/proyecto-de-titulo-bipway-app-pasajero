import '../models/transaction.dart';

class MockData {
  static double get balance => 15750;

  static List<Transaction> get transactions => [
        Transaction(
          id: '1',
          description: 'Pasaje bus interurbano',
          amount: 3500,
          date: DateTime(2026, 6, 18, 14, 30),
          type: TransactionType.expense,
        ),
        Transaction(
          id: '2',
          description: 'Recarga BipWay',
          amount: 10000,
          date: DateTime(2026, 6, 17, 10, 15),
          type: TransactionType.income,
        ),
        Transaction(
          id: '3',
          description: 'Pasaje bus interurbano',
          amount: 3500,
          date: DateTime(2026, 6, 16, 8, 45),
          type: TransactionType.expense,
        ),
        Transaction(
          id: '4',
          description: 'Recarga BipWay',
          amount: 5000,
          date: DateTime(2026, 6, 15, 16, 20),
          type: TransactionType.income,
        ),
        Transaction(
          id: '5',
          description: 'Pasaje bus interurbano',
          amount: 3500,
          date: DateTime(2026, 6, 14, 7, 0),
          type: TransactionType.expense,
        ),
        Transaction(
          id: '6',
          description: 'Recarga BipWay',
          amount: 15000,
          date: DateTime(2026, 6, 12, 11, 30),
          type: TransactionType.income,
        ),
      ];
}
