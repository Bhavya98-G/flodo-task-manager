import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/task.dart';

/// Service that communicates with the FastAPI backend.
class ApiService {
  // Use the backend container name in Docker, or localhost for local dev
  static const String _baseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://localhost:8000',
  );

  final http.Client _client;

  ApiService({http.Client? client}) : _client = client ?? http.Client();

  // ─── Task Endpoints ───

  /// Fetch all tasks, optionally filtered by search query.
  Future<List<Task>> getTasks({String? search}) async {
    String url = '$_baseUrl/tasks';
    if (search != null && search.isNotEmpty) {
      url += '?search=${Uri.encodeComponent(search)}';
    }
    final response = await _client.get(Uri.parse(url));
    _checkResponse(response);
    final data = jsonDecode(response.body) as Map<String, dynamic>;
    final tasksList = data['tasks'] as List;
    return tasksList.map((json) => Task.fromJson(json)).toList();
  }

  /// Search tasks for autocomplete.
  Future<List<Task>> searchTasks(String query, {int limit = 10}) async {
    final url =
        '$_baseUrl/tasks/search?q=${Uri.encodeComponent(query)}&limit=$limit';
    final response = await _client.get(Uri.parse(url));
    _checkResponse(response);
    final data = jsonDecode(response.body) as List;
    return data.map((json) => Task.fromJson(json)).toList();
  }

  /// Get a single task by ID.
  Future<Task> getTask(int id) async {
    final response = await _client.get(Uri.parse('$_baseUrl/tasks/$id'));
    _checkResponse(response);
    return Task.fromJson(jsonDecode(response.body));
  }

  /// Create a new task.
  Future<Task> createTask(Task task) async {
    final response = await _client.post(
      Uri.parse('$_baseUrl/tasks'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode(task.toJson()),
    );
    _checkResponse(response, successCode: 201);
    return Task.fromJson(jsonDecode(response.body));
  }

  /// Update an existing task.
  Future<Task> updateTask(int id, Map<String, dynamic> updates) async {
    final response = await _client.put(
      Uri.parse('$_baseUrl/tasks/$id'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode(updates),
    );
    _checkResponse(response);
    return Task.fromJson(jsonDecode(response.body));
  }

  /// Delete a task.
  Future<void> deleteTask(int id) async {
    final response = await _client.delete(Uri.parse('$_baseUrl/tasks/$id'));
    if (response.statusCode != 204) {
      _checkResponse(response);
    }
  }

  // ─── Draft Endpoints ───

  /// Get saved draft data.
  Future<DraftData> getDraft(String clientId) async {
    final response =
        await _client.get(Uri.parse('$_baseUrl/drafts/$clientId'));
    _checkResponse(response);
    return DraftData.fromJson(jsonDecode(response.body));
  }

  /// Save draft data.
  Future<void> saveDraft(String clientId, DraftData draft) async {
    await _client.post(
      Uri.parse('$_baseUrl/drafts/$clientId'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode(draft.toJson()),
    );
  }

  /// Clear draft data.
  Future<void> clearDraft(String clientId) async {
    await _client.delete(Uri.parse('$_baseUrl/drafts/$clientId'));
  }

  // ─── Helpers ───

  void _checkResponse(http.Response response, {int successCode = 200}) {
    if (response.statusCode != successCode) {
      String message;
      try {
        final body = jsonDecode(response.body);
        message = body['detail'] ?? 'Unknown error';
      } catch (_) {
        message = 'HTTP ${response.statusCode}: ${response.reasonPhrase}';
      }
      throw ApiException(message, response.statusCode);
    }
  }
}

class ApiException implements Exception {
  final String message;
  final int statusCode;

  ApiException(this.message, this.statusCode);

  @override
  String toString() => 'ApiException($statusCode): $message';
}
