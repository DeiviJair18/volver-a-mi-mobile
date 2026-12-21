class UnsentLetterModel {
  const UnsentLetterModel({
    required this.id,
    required this.content,
    required this.createdAt,
    this.title,
  });

  final String id;
  final String? title;
  final String content;
  final DateTime createdAt;

  static const _shortMonthsEs = [
    'ene',
    'feb',
    'mar',
    'abr',
    'may',
    'jun',
    'jul',
    'ago',
    'sep',
    'oct',
    'nov',
    'dic',
  ];

  String get formattedDate {
    final month = _shortMonthsEs[(createdAt.month - 1).clamp(0, 11)];
    final hour = createdAt.hour.toString().padLeft(2, '0');
    final minute = createdAt.minute.toString().padLeft(2, '0');
    return '${createdAt.day} $month ${createdAt.year} · $hour:$minute';
  }

  String get displayTitle {
    final trimmed = title?.trim() ?? '';
    if (trimmed.isNotEmpty) return trimmed;
    final month = _shortMonthsEs[(createdAt.month - 1).clamp(0, 11)];
    return 'Carta del ${createdAt.day} $month ${createdAt.year}';
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'content': content,
    'created_at': createdAt.toIso8601String(),
  };

  factory UnsentLetterModel.fromJson(Map<String, dynamic> json) {
    final rawTitle = json['title']?.toString().trim();
    return UnsentLetterModel(
      id: (json['id'] ?? '').toString(),
      title: (rawTitle != null && rawTitle.isNotEmpty) ? rawTitle : null,
      content: (json['content'] ?? '').toString(),
      createdAt:
          DateTime.tryParse((json['created_at'] ?? '').toString()) ??
          DateTime.now(),
    );
  }
}
