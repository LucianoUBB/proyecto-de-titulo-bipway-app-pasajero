import 'package:intl/intl.dart';

class Transaction {
  final String id;
  final String description;
  final double amount;
  final DateTime date;
  final TransactionType type;

  Transaction({
    required this.id,
    required this.description,
    required this.amount,
    required this.date,
    required this.type,
  });

  String get formattedDate => DateFormat('dd/MM/yyyy HH:mm').format(date);

  String get formattedAmount {
    final formatter = NumberFormat.currency(
      locale: 'es_CL',
      symbol: '\$',
      decimalDigits: 0,
    );
    return type == TransactionType.expense
        ? '-${formatter.format(amount)}'
        : '+${formatter.format(amount)}';
  }
}

enum TransactionType { income, expense }
