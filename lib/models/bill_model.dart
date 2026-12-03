class BillModel {
  static int _lastGeneratedId =
      DateTime.now().microsecondsSinceEpoch.remainder(1000000000);

  static int _generateId() {
    _lastGeneratedId++;

    if (_lastGeneratedId > 1000000000) {
      _lastGeneratedId = 1;
    }

    return _lastGeneratedId;
  }

  final int id;
  final String title;
  final String category;
  final double amount;
  final DateTime dueDate;
  final bool isPaid;

  BillModel({
    int? id,
    required this.title,
    required this.category,
    required this.amount,
    required this.dueDate,
    this.isPaid = false,
  }) : id = id ?? _generateId() {
    if (id != null && id > _lastGeneratedId) {
      _lastGeneratedId = id;
    }
  }

  BillModel copyWith({
    int? id,
    String? title,
    String? category,
    double? amount,
    DateTime? dueDate,
    bool? isPaid,
  }) {
    return BillModel(
      id: id ?? this.id,
      title: title ?? this.title,
      category: category ?? this.category,
      amount: amount ?? this.amount,
      dueDate: dueDate ?? this.dueDate,
      isPaid: isPaid ?? this.isPaid,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'category': category,
      'amount': amount,
      'dueDate': dueDate.toIso8601String(),
      'isPaid': isPaid,
    };
  }

  factory BillModel.fromJson(Map<String, dynamic> json) {
    return BillModel(
      id: (json['id'] as num?)?.toInt(),
      title: json['title'] as String,
      category: json['category'] as String,
      amount: (json['amount'] as num).toDouble(),
      dueDate: DateTime.parse(json['dueDate'] as String),
      isPaid: json['isPaid'] as bool? ?? false,
    );
  }
}
