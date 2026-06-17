import 'dart:convert';

class Moment {
  final String id;
  final String title;
  final String description;
  final String? imageUrl;
  final String? authorName;
  final String? authorAvatarUrl;
  final bool hasStructuredContent;

  const Moment({
    required this.id,
    required this.title,
    required this.description,
    required this.imageUrl,
    this.authorName,
    this.authorAvatarUrl,
    this.hasStructuredContent = false,
  });

  factory Moment.fromJson(Map<String, dynamic> json) {
    final medias = json['medias'] as List<dynamic>? ?? [];

    String? firstImage;
    for (final m in medias) {
      if (m is Map<String, dynamic> && m['content_type'] == 'image') {
        firstImage = m['media_filename'] as String?;
        break;
      }
    }

    final creator = json['creator'] as Map<String, dynamic>?;

    final rawDescription = (json['description'] as String?)?.trim() ?? '';
    final parsed = _parseDescription(rawDescription);

    return Moment(
      id: json['id']?.toString() ?? UniqueKey._generate(),
      title: (json['title'] as String?)?.trim() ?? '',
      description: parsed.text,
      imageUrl: firstImage,
      authorName: creator?['standard_username'] as String?,
      authorAvatarUrl: creator?['avatarImage'] as String?,
      hasStructuredContent: parsed.isStructured,
    );
  }

  static _ParsedDescription _parseDescription(String raw) {
    if (raw.isEmpty) return const _ParsedDescription('', false);

    final trimmed = raw.trimLeft();
    final looksLikeJson = trimmed.startsWith('{') || trimmed.startsWith('[');
    if (!looksLikeJson) return _ParsedDescription(raw, false);

    try {
      final decoded = jsonDecode(raw);

      if (decoded is Map<String, dynamic> && decoded['question'] is List) {
        return const _ParsedDescription('', true);
      }

      return const _ParsedDescription('', true);
    } catch (_) {
      return const _ParsedDescription('', false);
    }
  }
}

class _ParsedDescription {
  final String text;
  final bool isStructured;
  const _ParsedDescription(this.text, this.isStructured);
}

class UniqueKey {
  static int _counter = 0;
  static String _generate() =>
      'moment_${DateTime.now().microsecondsSinceEpoch}_${_counter++}';
}
