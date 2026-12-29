class InspirationItemModel {
  const InspirationItemModel({
    required this.id,
    required this.type,
    required this.title,
    this.summary,
    this.content,
    this.url,
    this.embedUrl,
    this.isVertical = false,
    this.thumbnailUrl,
    this.category,
    this.isFeatured = false,
    this.isPublished = true,
    this.sortOrder = 0,
    this.authorName,
    this.createdAt,
  });

  final int id;
  final String type; // 'story' | 'video' | 'channel'
  final String title;
  final String? summary;
  final String? content;
  final String? url;
  final String? embedUrl;
  final bool isVertical;
  final String? thumbnailUrl;
  final String? category;
  final bool isFeatured;
  final bool isPublished;
  final int sortOrder;
  final String? authorName;
  final DateTime? createdAt;

  bool get isStory => type == 'story';
  bool get isVideo => type == 'video';
  bool get isChannel => type == 'channel';
  bool get hasEmbed => embedUrl != null && embedUrl!.trim().isNotEmpty;
  bool get isInstagram => platformLabel == 'Instagram';
  bool get isInstagramPost {
    if (!isInstagram) return false;
    final path = (Uri.tryParse((url ?? '').trim())?.path ?? '').toLowerCase();
    return path.startsWith('/p/');
  }

  String get externalButtonLabel {
    final platform = platformLabel;
    if (platform != null && platform != 'Web') {
      return 'Abrir en $platform';
    }
    return 'Abrir enlace';
  }

  String get typeLabel => switch (type) {
    'story' => 'Relato',
    'video' => 'Video',
    'channel' => 'Canal',
    _ => 'Recurso',
  };

  String? get platformLabel {
    final raw = (url ?? '').trim().toLowerCase();
    if (raw.isEmpty) return null;
    final host = Uri.tryParse(raw)?.host.toLowerCase() ?? raw;
    if (host.contains('tiktok.com')) return 'TikTok';
    if (host.contains('youtube.com') || host.contains('youtu.be')) {
      return 'YouTube';
    }
    if (host.contains('instagram.com') || host.contains('instagr.am')) {
      return 'Instagram';
    }
    if (host.contains('spotify.com')) return 'Spotify';
    if (host.contains('x.com') || host.contains('twitter.com')) return 'X';
    if (host.contains('facebook.com') || host.contains('fb.watch')) {
      return 'Facebook';
    }
    if (host.contains('twitch.tv')) return 'Twitch';
    return 'Web';
  }

  String get actionLabel {
    final platform = platformLabel;
    if (platform == 'TikTok') {
      return isChannel ? 'Abrir perfil en TikTok' : 'Ver en TikTok';
    }
    if (platform == 'YouTube') {
      return isChannel ? 'Abrir canal en YouTube' : 'Ver en YouTube';
    }
    if (platform == 'Instagram') {
      return isChannel ? 'Abrir perfil en Instagram' : 'Ver en Instagram';
    }
    if (platform == 'Spotify') {
      return 'Escuchar en Spotify';
    }
    if (platform != null && platform != 'Web') {
      return 'Abrir en $platform';
    }
    return isChannel ? 'Abrir canal' : 'Ver video';
  }

  factory InspirationItemModel.fromJson(Map<String, dynamic> json) {
    String? parsedAuthor;
    final author = json['author'];
    if (author is Map<String, dynamic> && author['name'] != null) {
      parsedAuthor = author['name'].toString();
    }

    final rawEmbedUrl = (json['embed_url'] as String?)?.trim();

    return InspirationItemModel(
      id: (json['id'] is int)
          ? json['id'] as int
          : int.tryParse('${json['id']}') ?? 0,
      type: (json['type'] ?? 'story').toString(),
      title: (json['title'] ?? '').toString(),
      summary: json['summary'] as String?,
      content: json['content'] as String?,
      url: json['url'] as String?,
      embedUrl: (rawEmbedUrl != null && rawEmbedUrl.isNotEmpty)
          ? rawEmbedUrl
          : null,
      isVertical: json['is_vertical'] == true,
      thumbnailUrl: json['thumbnail_url'] as String?,
      category: json['category'] as String?,
      isFeatured: json['is_featured'] == true,
      isPublished: json['is_published'] != false,
      sortOrder: (json['sort_order'] is int)
          ? json['sort_order'] as int
          : int.tryParse('${json['sort_order']}') ?? 0,
      authorName: parsedAuthor,
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'].toString())
          : null,
    );
  }
}
