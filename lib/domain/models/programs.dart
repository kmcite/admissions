class Program {
  Program({
    this.id = '',
    this.name = '',
    this.category = '',
    this.description = '',
    this.editing = false,
    this.fees = 2300,
  });

  String id;
  String name;
  String category;
  String description;
  bool editing;
  int fees;

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'category': category,
    'description': description,
    'editing': editing,
    'fees': fees,
  };

  factory Program.fromJson(Map<String, dynamic> json) => Program(
    id: json['id'] as String? ?? '',
    name: json['name'] as String? ?? '',
    category: json['category'] as String? ?? '',
    description: json['description'] as String? ?? '',
    editing: json['editing'] as bool? ?? false,
    fees: (json['fees'] as num?)?.toInt() ?? 2300,
  );
}
