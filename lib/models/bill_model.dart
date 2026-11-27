
class BillModel {
  final String title;
  final String category;
  final double amount;
  final DateTime dueDate;
  final bool isPaid;

  const BillModel({
    required this.title,
    required this.category,
    required this.amount,
    required this.dueDate,
    this.isPaid = false,
  });

  BillModel copyWith({bool? isPaid}) {
    return BillModel(
      title: title,
      category: category,
      amount: amount,
      dueDate: dueDate,
      isPaid: isPaid ?? this.isPaid,
    );
  }
}
