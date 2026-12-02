import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/analysis.dart';

/// Set at build time: flutter run --dart-define=API_URL=https://...
const defaultApiUrl = String.fromEnvironment('API_URL', defaultValue: 'https://medilens-api.onrender.com');

class ApiException implements Exception {
  const ApiException(this.message);

  /// A sentence that can be shown to the user as it is.
  final String message;

  @override
  String toString() => message;
}

class MediLensApi {
  MediLensApi({http.Client? client, String baseUrl = defaultApiUrl})
      : _client = client ?? http.Client(),
        _baseUrl = baseUrl.endsWith('/') ? baseUrl.substring(0, baseUrl.length - 1) : baseUrl;

  final http.Client _client;
  final String _baseUrl;

  /// Sends only the text of the prescription; the photo never leaves the phone.
  Future<Analysis> analyze(String text) async {
    final http.Response response;
    try {
      response = await _client
          .post(
            Uri.parse('$_baseUrl/analyze'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({'text': text}),
          )
          .timeout(const Duration(seconds: 60));
    } on TimeoutException {
      throw const ApiException('MediLens is taking too long to answer. Please try again.');
    } on http.ClientException {
      throw const ApiException('Could not reach MediLens. Check your internet connection and try again.');
    }

    if (response.statusCode == 422) {
      throw const ApiException('The prescription text is empty or too long.');
    }
    if (response.statusCode != 200) {
      throw const ApiException('Something went wrong on our side. Please try again.');
    }
    return Analysis.fromJson(jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>);
  }
}
