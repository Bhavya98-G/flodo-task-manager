import 'dart:async';
import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';
import '../models/task.dart';
import '../services/api_service.dart';

/// Global state management for tasks using ChangeNotifier (Provider).
class TaskProvider extends ChangeNotifier {
  final ApiService _apiService;
  final String _clientId;

  List<Task> _tasks = [];
  bool _isLoading = false;
  bool _isSaving = false;
  String? _errorMessage;
  String _searchQuery = '';
  Timer? _searchDebounce;
  Timer? _draftDebounce;
  DraftData _currentDraft = DraftData();

  TaskProvider({ApiService? apiService})
      : _apiService = apiService ?? ApiService(),
        _clientId = const Uuid().v4();

  // ─── Getters ───
  List<Task> get tasks => _tasks;
  bool get isLoading => _isLoading;
  bool get isSaving => _isSaving;
  String? get errorMessage => _errorMessage;
  String get searchQuery => _searchQuery;
  DraftData get currentDraft => _currentDraft;
  String get clientId => _clientId;

  /// Get the current list of tasks (search filtering is delegated to the backend).
  List<Task> get filteredTasks => _tasks;

  /// Get task counts by status.
  Map<String, int> get statusCounts {
    return {
      'Todo': _tasks.where((t) => t.status == 'Todo').length,
      'In Progress': _tasks.where((t) => t.status == 'In Progress').length,
      'Done': _tasks.where((t) => t.status == 'Done').length,
    };
  }

  /// Find a task by id.
  Task? findById(int id) {
    try {
      return _tasks.firstWhere((t) => t.id == id);
    } catch (_) {
      return null;
    }
  }

  // ─── Actions ───

  /// Fetch all tasks from the API.
  Future<void> fetchTasks() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _tasks = await _apiService.getTasks();
    } catch (e) {
      _errorMessage = 'Failed to load tasks: $e';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Create a new task with the required 2-second loading delay.
  Future<bool> createTask(Task task) async {
    _isSaving = true;
    _errorMessage = null;
    notifyListeners();

    try {
      // Required 2-second delay as per specification
      await Future.delayed(const Duration(seconds: 2));
      final created = await _apiService.createTask(task);
      _tasks.insert(0, created);
      // Clear draft on successful create
      await clearDraft();
      return true;
    } catch (e) {
      _errorMessage = 'Failed to create task: $e';
      return false;
    } finally {
      _isSaving = false;
      notifyListeners();
    }
  }

  /// Update an existing task with the 2-second delay.
  Future<bool> updateTask(int id, Map<String, dynamic> updates) async {
    _isSaving = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await Future.delayed(const Duration(seconds: 2));
      final updated = await _apiService.updateTask(id, updates);
      final index = _tasks.indexWhere((t) => t.id == id);
      if (index != -1) {
        _tasks[index] = updated;
      }
      // Refresh entire list since blocked status of other tasks may change
      await _refreshTasksQuietly();
      return true;
    } catch (e) {
      _errorMessage = 'Failed to update task: $e';
      return false;
    } finally {
      _isSaving = false;
      notifyListeners();
    }
  }

  /// Delete a task.
  Future<bool> deleteTask(int id) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await _apiService.deleteTask(id);
      _tasks.removeWhere((t) => t.id == id);
      // Refresh since blocked statuses may change
      await _refreshTasksQuietly();
      return true;
    } catch (e) {
      _errorMessage = 'Failed to delete task: $e';
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Debounced server-side search – waits 400ms before executing.
  void setSearchQuery(String query) {
    _searchDebounce?.cancel();
    _searchDebounce = Timer(const Duration(milliseconds: 400), () async {
      _searchQuery = query;
      _isLoading = true;
      notifyListeners();

      try {
        if (query.isEmpty) {
          _tasks = await _apiService.getTasks();
        } else {
          // Hits the Python API for optimized server-side search
          _tasks = await _apiService.getTasks(search: query);
        }
      } catch (e) {
        _errorMessage = 'Search failed: $e';
      } finally {
        _isLoading = false;
        notifyListeners();
      }
    });
  }

  void clearSearch() {
    _searchQuery = '';
    _searchDebounce?.cancel();
    fetchTasks();
  }

  // ─── Draft Management ───

  void updateDraft(DraftData draft) {
    _currentDraft = draft;
    // Debounce saving to the backend
    _draftDebounce?.cancel();
    _draftDebounce = Timer(const Duration(milliseconds: 800), () {
      _saveDraftToServer();
    });
    notifyListeners();
  }

  Future<void> loadDraft() async {
    try {
      _currentDraft = await _apiService.getDraft(_clientId);
    } catch (_) {
      _currentDraft = DraftData();
    }
    notifyListeners();
  }

  Future<void> clearDraft() async {
    _currentDraft = DraftData();
    try {
      await _apiService.clearDraft(_clientId);
    } catch (_) {
      // Silently handle
    }
    notifyListeners();
  }

  Future<void> _saveDraftToServer() async {
    try {
      await _apiService.saveDraft(_clientId, _currentDraft);
    } catch (_) {
      // Silently handle
    }
  }

  /// Silently refresh tasks without showing loading indicator.
  Future<void> _refreshTasksQuietly() async {
    try {
      _tasks = await _apiService.getTasks();
    } catch (_) {
      // Keep existing tasks on error
    }
    notifyListeners();
  }

  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _draftDebounce?.cancel();
    super.dispose();
  }
}
