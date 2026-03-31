/// Task model representing a task entity from the API.
class Task {
  final int? id;
  final String title;
  final String description;
  final String status;
  final String priority;
  final int? blockedById;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  final bool isBlocked;

  Task({
    this.id,
    required this.title,
    this.description = '',
    this.status = 'Todo',
    this.priority = 'Medium',
    this.blockedById,
    this.createdAt,
    this.updatedAt,
    this.isBlocked = false,
  });

  factory Task.fromJson(Map<String, dynamic> json) {
    return Task(
      id: json['id'] as int?,
      title: json['title'] as String,
      description: json['description'] as String? ?? '',
      status: json['status'] as String? ?? 'Todo',
      priority: json['priority'] as String? ?? 'Medium',
      blockedById: json['blocked_by_id'] as int?,
      createdAt: json['created_at'] != null
          ? DateTime.parse(json['created_at'] as String)
          : null,
      updatedAt: json['updated_at'] != null
          ? DateTime.parse(json['updated_at'] as String)
          : null,
      isBlocked: json['is_blocked'] as bool? ?? false,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'title': title,
      'description': description,
      'status': status,
      'priority': priority,
      'blocked_by_id': blockedById,
    };
  }

  Task copyWith({
    int? id,
    String? title,
    String? description,
    String? status,
    String? priority,
    int? blockedById,
    DateTime? createdAt,
    DateTime? updatedAt,
    bool? isBlocked,
    bool clearBlockedBy = false,
  }) {
    return Task(
      id: id ?? this.id,
      title: title ?? this.title,
      description: description ?? this.description,
      status: status ?? this.status,
      priority: priority ?? this.priority,
      blockedById: clearBlockedBy ? null : (blockedById ?? this.blockedById),
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      isBlocked: isBlocked ?? this.isBlocked,
    );
  }

  @override
  String toString() => 'Task(id: $id, title: $title, status: $status)';
}

/// Draft data for saving form state.
class DraftData {
  final String title;
  final String description;
  final String priority;
  final int? blockedById;

  DraftData({
    this.title = '',
    this.description = '',
    this.priority = 'Medium',
    this.blockedById,
  });

  factory DraftData.fromJson(Map<String, dynamic> json) {
    return DraftData(
      title: json['title'] as String? ?? '',
      description: json['description'] as String? ?? '',
      priority: json['priority'] as String? ?? 'Medium',
      blockedById: json['blocked_by_id'] as int?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'title': title,
      'description': description,
      'priority': priority,
      'blocked_by_id': blockedById,
    };
  }

  bool get isEmpty => title.isEmpty && description.isEmpty;
}
