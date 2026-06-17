import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/moment.dart';
import 'package:flutter/foundation.dart' show debugPrint;

class MomentsPage {
  final List<Moment> moments;
  final String? nextTag;
  const MomentsPage({required this.moments, required this.nextTag});
}

class MomentsApiService {
  static const _baseUrl = 'https://pbapi.forwen.com/v5/moments';
  static const _perPage = 8;
  static const _tagHeaderName = 'Tag';
  final http.Client _client;
  MomentsApiService({http.Client? client}) : _client = client ?? http.Client();

  Future<MomentsPage> fetchPage({String? tag}) async {
    final uri = Uri.parse(
      '$_baseUrl?refresh=1&type=0&auth=0&per_page=$_perPage',
    );

    final headers = <String, String>{
      'Accept': 'application/json',
      if (tag != null) _tagHeaderName: tag,
    };

    debugPrint('[API] Requesting $uri with headers: $headers');

    final response = await _client.get(uri, headers: headers);

    debugPrint('[API] Response status: ${response.statusCode}');
    debugPrint('[API] Response headers: ${response.headers}');
    debugPrint('[API] Body length: ${response.bodyBytes.length}');

    if (response.statusCode == 204) {
      final nextTag = response.headers[_tagHeaderName.toLowerCase()];
      debugPrint('[API] Got 204, extracted nextTag: $nextTag');
      return MomentsPage(
        moments: const [],
        nextTag: (nextTag == null || nextTag.isEmpty) ? null : nextTag,
      );
    }

    if (response.statusCode != 200) {
      throw MomentsApiException(
        'Request failed with status ${response.statusCode}',
        statusCode: response.statusCode,
      );
    }

    final nextTag = response.headers[_tagHeaderName.toLowerCase()];
    debugPrint('[API] Extracted nextTag: $nextTag');

    final decoded =
        jsonDecode(utf8.decode(response.bodyBytes)) as List<dynamic>;

    final moments =
        decoded.whereType<Map<String, dynamic>>().map(Moment.fromJson).toList();

    return MomentsPage(
      moments: moments,
      nextTag: (nextTag == null || nextTag.isEmpty) ? null : nextTag,
    );
  }

  void dispose() => _client.close();
}

class MomentsApiException implements Exception {
  final String message;
  final int? statusCode;
  MomentsApiException(this.message, {this.statusCode});

  @override
  String toString() => 'MomentsApiException: $message';
}
