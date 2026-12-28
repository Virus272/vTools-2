import 'dart:convert';

import 'package:http/http.dart' as http;

class GutenbergBook {
  const GutenbergBook({
    required this.id,
    required this.title,
    required this.authors,
    required this.subjects,
    required this.languages,
    this.downloadCount,
    this.webUrl,
  });
  final int id;
  final String title;
  final List<String> authors, subjects, languages;
  final int? downloadCount;
  final String? webUrl;
  factory GutenbergBook.fromJson(Map<String, dynamic> json) {
    final formats = json['formats'] is Map ? json['formats'] as Map : const {};
    final url =
        formats['text/html'] ??
        formats['application/epub+zip'] ??
        formats['text/plain; charset=utf-8'];
    return GutenbergBook(
      id: json['id'] is int ? json['id'] as int : 0,
      title: json['title'] is String ? json['title'] as String : 'Untitled',
      authors: (json['authors'] as List? ?? [])
          .whereType<Map>()
          .map((e) => '${e['name'] ?? ''}')
          .where((e) => e.isNotEmpty)
          .toList(),
      subjects: (json['subjects'] as List? ?? []).whereType<String>().toList(),
      languages: (json['languages'] as List? ?? [])
          .whereType<String>()
          .toList(),
      downloadCount: json['download_count'] is int
          ? json['download_count'] as int
          : null,
      webUrl: url is String && Uri.tryParse(url)?.hasScheme == true
          ? url
          : null,
    );
  }
}

class BookPage {
  const BookPage(this.books, this.next, this.previous);
  final List<GutenbergBook> books;
  final String? next, previous;
}

class GutendexClient {
  GutendexClient({http.Client? client}) : _client = client ?? http.Client();
  final http.Client _client;
  Future<BookPage> search({
    String query = '',
    String? language,
    String? nextUrl,
  }) async {
    final uri = nextUrl == null
        ? Uri.https('gutendex.com', '/books', {
            if (query.trim().isNotEmpty) 'search': query.trim(),
            if (language != null && language.isNotEmpty) 'languages': language,
          })
        : Uri.parse(nextUrl);
    final response = await _client
        .get(uri)
        .timeout(const Duration(seconds: 15));
    if (response.statusCode != 200) {
      throw Exception(
        'Gutendex returned HTTP ${response.statusCode}. Try again.',
      );
    }
    final decoded = jsonDecode(response.body);
    if (decoded is! Map<String, dynamic> || decoded['results'] is! List) {
      throw const FormatException('Gutendex returned an unexpected response.');
    }
    return BookPage(
      (decoded['results'] as List)
          .whereType<Map<String, dynamic>>()
          .map(GutenbergBook.fromJson)
          .toList(),
      decoded['next'] is String ? decoded['next'] as String : null,
      decoded['previous'] is String ? decoded['previous'] as String : null,
    );
  }
}
