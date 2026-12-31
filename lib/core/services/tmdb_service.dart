import 'dart:convert';

import 'package:http/http.dart' as http;

class TMDBService {
  static const String _baseUrl = 'https://api.themoviedb.org/3';

  // Replace this with your TMDB API Read Access Token.
  static const String _apiKey = 'put your TMDB API Read Access Token here';

  TMDBService({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;

  Future<List<dynamic>> getTrendingSeries() async {
    final url = Uri.parse('$_baseUrl/trending/tv/week?api_key=$_apiKey');

    final response = await _client.get(url);

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      return data['results'];
    } else {
      throw Exception('Failed to load trending series: ${response.statusCode}');
    }
  }

  Future<List<dynamic>> searchSeries(String query) async {
    final url = Uri.parse(
      '$_baseUrl/search/tv?api_key=$_apiKey&query=${Uri.encodeQueryComponent(query)}',
    );

    final response = await _client.get(url);

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      return data['results'];
    } else {
      throw Exception('Failed to search series: ${response.statusCode}');
    }
  }

  Future<Map<String, dynamic>> getSeriesDetails(int seriesId) async {
    final url = Uri.parse('$_baseUrl/tv/$seriesId?api_key=$_apiKey');
    final response = await _client.get(url);

    if (response.statusCode != 200) {
      throw Exception('Failed to load series details: ${response.statusCode}');
    }

    final data = jsonDecode(response.body);
    if (data is! Map<String, dynamic>) {
      throw const FormatException('Invalid series details response.');
    }
    return data;
  }

  Future<Map<String, dynamic>> getSeasonDetails(
    int seriesId,
    int seasonNumber,
  ) async {
    final url = Uri.parse(
      '$_baseUrl/tv/$seriesId/season/$seasonNumber?api_key=$_apiKey',
    );
    final response = await _client.get(url);

    if (response.statusCode != 200) {
      throw Exception('Failed to load season episodes: ${response.statusCode}');
    }

    final data = jsonDecode(response.body);
    if (data is! Map<String, dynamic>) {
      throw const FormatException('Invalid season details response.');
    }
    return data;
  }

  void dispose() {
    _client.close();
  }
}
