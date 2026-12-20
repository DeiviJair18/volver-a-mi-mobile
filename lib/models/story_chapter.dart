class StoryChapterModel {
  const StoryChapterModel({
    required this.id,
    required this.chapterNumber,
    required this.title,
    required this.content,
    this.highlightQuote,
    this.isPublished = true,
  });

  final int id;
  final int chapterNumber;
  final String title;
  final String content;
  final String? highlightQuote;
  final bool isPublished;

  List<String> get paragraphs => content
      .split(RegExp(r'\n\s*\n'))
      .map((p) => p.trim())
      .where((p) => p.isNotEmpty)
      .toList();

  factory StoryChapterModel.fromJson(Map<String, dynamic> json) {
    return StoryChapterModel(
      id: (json['id'] is int)
          ? json['id'] as int
          : int.tryParse('${json['id']}') ?? 0,
      chapterNumber: (json['chapter_number'] is int)
          ? json['chapter_number'] as int
          : int.tryParse('${json['chapter_number']}') ?? 1,
      title: (json['title'] ?? '').toString(),
      content: (json['content'] ?? '').toString(),
      highlightQuote: json['highlight_quote'] as String?,
      isPublished: json['is_published'] != false,
    );
  }
}
