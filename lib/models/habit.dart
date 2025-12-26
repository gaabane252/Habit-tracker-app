import 'package:cloud_firestore/cloud_firestore.dart';

class Habit {
  final String id;
  final String title;
  final String frequency;
  final bool reminderEnabled;
  final DateTime? reminderTime;
  final DateTime createdAt;
  final bool isCompleted;
  final DateTime? lastCompleted;
  final int streak;
  String? documentId; // Firestore document ID

  Habit({
    String? id,
    required this.title,
    required this.frequency,
    this.reminderEnabled = false,
    this.reminderTime,
    DateTime? createdAt,
    this.isCompleted = false,
    this.lastCompleted,
    this.streak = 0,
    this.documentId,
  }) : id = id ?? DateTime.now().millisecondsSinceEpoch.toString(),
       createdAt = createdAt ?? DateTime.now();

  Habit copyWith({
    String? id,
    String? title,
    String? frequency,
    bool? reminderEnabled,
    DateTime? reminderTime,
    DateTime? createdAt,
    bool? isCompleted,
    DateTime? lastCompleted,
    int? streak,
    String? documentId,
  }) {
    return Habit(
      id: id ?? this.id,
      title: title ?? this.title,
      frequency: frequency ?? this.frequency,
      reminderEnabled: reminderEnabled ?? this.reminderEnabled,
      reminderTime: reminderTime ?? this.reminderTime,
      createdAt: createdAt ?? this.createdAt,
      isCompleted: isCompleted ?? this.isCompleted,
      lastCompleted: lastCompleted ?? this.lastCompleted,
      streak: streak ?? this.streak,
      documentId: documentId ?? this.documentId,
    );
  }

  // Convert Habit to Map for Firestore
  Map<String, dynamic> toMap() {
    final map = {
      'id': id,
      'title': title,
      'frequency': frequency,
      'reminderEnabled': reminderEnabled,
      'reminderTime': reminderTime?.toIso8601String(),
      'createdAt': FieldValue.serverTimestamp(), // Use server timestamp
      'isCompleted': isCompleted,
      'lastCompleted': lastCompleted?.toIso8601String(),
      'streak': streak,
      'updatedAt': FieldValue.serverTimestamp(),
    };
    
    if (documentId != null) {
      map['documentId'] = documentId;
    }
    
    return map;
  }

  // Convert from Map (handles both String and Timestamp)
  factory Habit.fromMap(Map<String, dynamic> map) {
    // Helper function to convert any date representation to DateTime
    DateTime? _parseDate(dynamic dateValue) {
      if (dateValue == null) return null;
      
      if (dateValue is Timestamp) {
        return dateValue.toDate();
      } else if (dateValue is String) {
        return DateTime.tryParse(dateValue);
      } else if (dateValue is DateTime) {
        return dateValue;
      }
      return null;
    }

    return Habit(
      id: map['id'] as String? ?? DateTime.now().millisecondsSinceEpoch.toString(),
      title: map['title'] as String? ?? '',
      frequency: map['frequency'] as String? ?? 'Daily',
      reminderEnabled: map['reminderEnabled'] as bool? ?? false,
      reminderTime: _parseDate(map['reminderTime']),
      createdAt: _parseDate(map['createdAt']) ?? DateTime.now(),
      isCompleted: map['isCompleted'] as bool? ?? false,
      lastCompleted: _parseDate(map['lastCompleted']),
      streak: (map['streak'] as int?) ?? 0,
      documentId: map['documentId'] as String?,
    );
  }

  // Factory method to create Habit from Firestore DocumentSnapshot
  factory Habit.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    final habit = Habit.fromMap(data);
    habit.documentId = doc.id; // Store Firestore document ID
    return habit;
  }

  // Helper method to check if habit is due today
  bool get isDueToday {
    final now = DateTime.now();
    switch (frequency.toLowerCase()) {
      case 'daily':
        return true;
      case 'weekly':
        // Check if it's the same weekday as creation
        return now.weekday == createdAt.weekday;
      case 'monthly':
        // Check if it's the same day of month
        return now.day == createdAt.day;
      default:
        return true;
    }
  }

  // Calculate streak based on completion
  int calculateUpdatedStreak(bool completedToday) {
    if (completedToday) {
      return streak + 1;
    } else {
      // Reset streak if missed
      return 0;
    }
  }

  @override
  String toString() {
    return 'Habit(id: $id, title: $title, frequency: $frequency, completed: $isCompleted, streak: $streak, documentId: $documentId)';
  }
}