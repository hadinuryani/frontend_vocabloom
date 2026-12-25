import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/vocabloom_models.dart';

class AuthResult {
  const AuthResult.success({required this.token, required this.user})
    : error = null;

  const AuthResult.failure(this.error) : token = null, user = null;

  final String? token;
  final VocabUser? user;
  final String? error;

  bool get isSuccess => user != null && error == null;
}

/// Pure HTTP client communicating directly with the Laravel for Go `/api/v1` contract.
class VocabloomApiClient {
  VocabloomApiClient({required this.baseUrl, http.Client? httpClient})
    : _injectedHttp = httpClient;

  String baseUrl;
  String? token;

  final http.Client? _injectedHttp;
  http.Client? _lazyHttp;
  http.Client get _http => _injectedHttp ?? (_lazyHttp ??= http.Client());

  Map<String, String> get _headers => {
    'Accept': 'application/json',
    'Content-Type': 'application/json',
    if (token != null) 'Authorization': 'Bearer $token',
  };

  Future<AuthResult> login({
    required String email,
    required String password,
  }) async {
    try {
      final res = await _http
          .post(
            Uri.parse('$baseUrl/login'),
            headers: _headers,
            body: jsonEncode({
              'email': email.trim(),
              'password': password,
              'device_name': 'Vocabloom Flutter',
            }),
          )
          .timeout(const Duration(seconds: 6));

      final body = _decodeMap(res.body);
      if (res.statusCode == 200) {
        return AuthResult.success(
          token: body['token'] as String?,
          user: VocabUser.fromJson(
            (body['user'] as Map<String, dynamic>?) ?? const {},
          ),
        );
      }
      return AuthResult.failure(
        (body['message'] as String?) ?? 'Login gagal (${res.statusCode}).',
      );
    } catch (_) {
      return AuthResult.failure(
        'Tidak dapat terhubung ke $baseUrl. Pastikan backend Laravel Go aktif.',
      );
    }
  }

  Future<AuthResult> register({
    required String name,
    required String email,
    required String password,
    required String studyDirection,
  }) async {
    try {
      final res = await _http
          .post(
            Uri.parse('$baseUrl/register'),
            headers: _headers,
            body: jsonEncode({
              'name': name.trim(),
              'email': email.trim(),
              'password': password,
              'study_direction': studyDirection,
              'device_name': 'Vocabloom Flutter',
            }),
          )
          .timeout(const Duration(seconds: 6));

      final body = _decodeMap(res.body);
      if (res.statusCode == 201 || res.statusCode == 200) {
        return AuthResult.success(
          token: body['token'] as String?,
          user: VocabUser.fromJson(
            (body['user'] as Map<String, dynamic>?) ?? const {},
          ),
        );
      }
      return AuthResult.failure(
        (body['message'] as String?) ?? 'Registrasi gagal (${res.statusCode}).',
      );
    } catch (_) {
      return AuthResult.failure('Server backend belum terjangkau di $baseUrl.');
    }
  }

  Future<void> logout() async {
    if (token == null) return;
    try {
      await _http
          .delete(Uri.parse('$baseUrl/logout'), headers: _headers)
          .timeout(const Duration(seconds: 3));
    } catch (_) {}
  }

  Future<GardenOverview?> fetchGarden() async {
    final res = await _http
        .get(Uri.parse('$baseUrl/garden'), headers: _headers)
        .timeout(const Duration(seconds: 6));

    if (res.statusCode != 200) return null;
    return GardenOverview.fromJson(_decodeMap(res.body));
  }

  Future<VocabUser?> updatePreferences({
    String? name,
    String? studyDirection,
    int? dailyNewLimit,
    int? dailyReviewLimit,
  }) async {
    final payload = <String, dynamic>{
      'name': ?name,
      'study_direction': ?studyDirection,
      'daily_new_limit': ?dailyNewLimit,
      'daily_review_limit': ?dailyReviewLimit,
    };

    final res = await _http
        .patch(
          Uri.parse('$baseUrl/me'),
          headers: _headers,
          body: jsonEncode(payload),
        )
        .timeout(const Duration(seconds: 6));
    if (res.statusCode != 200) return null;
    final map = _decodeMap(res.body);
    return VocabUser.fromJson(
      (map['user'] as Map<String, dynamic>?) ?? const {},
    );
  }

  Future<List<VocabCard>> fetchCards({
    String? partOfSpeech,
    String? topic,
    int? limit,
  }) async {
    final posFilter = partOfSpeech?.trim().toLowerCase();
    final topicFilter = topic?.trim().toLowerCase();
    final query = <String, String>{
      if (posFilter != null && posFilter.isNotEmpty)
        'part_of_speech': posFilter,
      if (topicFilter != null && topicFilter.isNotEmpty) 'topic': topicFilter,
      if (limit != null && limit > 0) 'limit': '$limit',
    };
    final uri = Uri.parse('$baseUrl/cards')
        .replace(queryParameters: query.isEmpty ? null : query);
    final res = await _http
        .get(uri, headers: _headers)
        .timeout(const Duration(seconds: 6));
    if (res.statusCode != 200) return const [];
    final map = _decodeMap(res.body);
    final raw = (map['cards'] as List<dynamic>?) ?? const [];
    return raw
        .map((e) => VocabCard.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<List<QuizQuestion>> fetchQuizQuestions({
    String? partOfSpeech,
    String? topic,
    String direction = 'mixed',
    int limit = 15,
  }) async {
    final posFilter = partOfSpeech?.trim().toLowerCase();
    final topicFilter = topic?.trim().toLowerCase();
    final query = <String, String>{
      if (posFilter != null && posFilter.isNotEmpty)
        'part_of_speech': posFilter,
      if (topicFilter != null && topicFilter.isNotEmpty) 'topic': topicFilter,
      if (direction.isNotEmpty) 'direction': direction,
      'limit': '$limit',
    };
    final uri = Uri.parse('$baseUrl/quiz/questions')
        .replace(queryParameters: query);
    final res = await _http
        .get(uri, headers: _headers)
        .timeout(const Duration(seconds: 6));
    if (res.statusCode != 200) return const [];
    final map = _decodeMap(res.body);
    final raw = (map['questions'] as List<dynamic>?) ?? const [];
    return raw
        .map((e) => QuizQuestion.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<List<StudyQueueItem>> fetchStudyQueue({
    required String direction,
    String? partOfSpeech,
    String? topic,
  }) async {
    final posFilter = partOfSpeech?.trim().toLowerCase();
    final topicFilter = topic?.trim().toLowerCase();
    final query = <String, String>{
      if (direction.isNotEmpty) 'direction': direction,
      if (posFilter != null && posFilter.isNotEmpty)
        'part_of_speech': posFilter,
      if (topicFilter != null && topicFilter.isNotEmpty) 'topic': topicFilter,
    };
    final uri = Uri.parse('$baseUrl/study/queue')
        .replace(queryParameters: query);
    final res = await _http
        .get(uri, headers: _headers)
        .timeout(const Duration(seconds: 6));
    if (res.statusCode != 200) return const [];
    final map = _decodeMap(res.body);
    final raw = (map['items'] as List<dynamic>?) ?? const [];
    return raw
        .map((e) => StudyQueueItem.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<ReviewOutcome?> submitReview({
    required int cardId,
    required int rating,
    required String direction,
    required String reviewMode,
    required int durationMs,
  }) async {
    final res = await _http
        .post(
          Uri.parse('$baseUrl/study/reviews'),
          headers: _headers,
          body: jsonEncode({
            'card_id': cardId,
            'rating': rating,
            'direction': direction,
            'review_mode': reviewMode,
            'duration_ms': durationMs,
          }),
        )
        .timeout(const Duration(seconds: 6));

    if (res.statusCode != 200) return null;
    final map = _decodeMap(res.body);
    if (map.isEmpty) return null;
    return ReviewOutcome.fromJson(map);
  }

  Future<CatalogSyncResult?> fetchCatalog({String? updatedSince}) async {
    final since = updatedSince?.trim();
    final uri = Uri.parse('$baseUrl/catalog').replace(
      queryParameters: (since != null && since.isNotEmpty)
          ? {'updated_since': since}
          : null,
    );
    final res = await _http
        .get(uri, headers: _headers)
        .timeout(const Duration(seconds: 6));
    if (res.statusCode != 200) return null;
    final map = _decodeMap(res.body);
    if (map.isEmpty) return null;
    return CatalogSyncResult.fromJson(map);
  }

  Future<LeaderboardResult?> fetchLeaderboard() async {
    final res = await _http
        .get(Uri.parse('$baseUrl/leaderboard'), headers: _headers)
        .timeout(const Duration(seconds: 6));
    if (res.statusCode != 200) return null;
    final map = _decodeMap(res.body);
    if (map.isEmpty) return null;
    return LeaderboardResult.fromJson(map, isFromServer: true);
  }

  Future<Map<String, dynamic>?> syncReviewsBatch(
    List<PendingGuestReview> reviews, {
    String mode = 'apply',
  }) async {
    if (reviews.isEmpty) return const {'synced_count': 0};
    final res = await _http
        .post(
          Uri.parse('$baseUrl/study/sync'),
          headers: _headers,
          body: jsonEncode({
            'mode': mode,
            'reviews': reviews.map((r) => r.toJson()).toList(),
          }),
        )
        .timeout(const Duration(seconds: 8));

    if (res.statusCode != 200) return null;
    return _decodeMap(res.body);
  }

  Future<int?> syncGuestReviews(
    List<PendingGuestReview> reviews, {
    String mode = 'merge_new',
  }) async {
    final map = await syncReviewsBatch(reviews, mode: mode);
    if (map == null) return null;
    return (map['synced_count'] as num?)?.toInt() ?? 0;
  }

  Map<String, dynamic> _decodeMap(String raw) {
    if (raw.isEmpty) return const {};
    final decoded = jsonDecode(raw);
    return decoded is Map<String, dynamic> ? decoded : const {};
  }
}
