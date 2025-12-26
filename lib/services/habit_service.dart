import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:habit_tracker/models/habit.dart';

class HabitService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  String? get userId => _auth.currentUser?.uid;

  // Get habits stream for current user with error handling for missing index
  Stream<List<Habit>> get habitsStream {
    if (userId == null) return Stream.value([]);
    
    try {
      return _firestore
          .collection('habits')
          .where('userId', isEqualTo: userId)
          .orderBy('createdAt', descending: true)
          .snapshots()
          .handleError((error) {
            print('Firestore query error: $error');
            // Return empty stream on index errors
            return Stream.value(const <Habit>[]);
          })
          .map((snapshot) => snapshot.docs
              .map((doc) => Habit.fromFirestore(doc))
              .toList());
    } catch (e) {
      print('Error creating habits stream: $e');
      return Stream.value([]);
    }
  }

  // Alternative method without ordering to avoid index requirement
  Stream<List<Habit>> get habitsStreamSimple {
    if (userId == null) return Stream.value([]);
    
    return _firestore
        .collection('habits')
        .where('userId', isEqualTo: userId)
        .snapshots()
        .map((snapshot) {
          var habits = snapshot.docs
              .map((doc) => Habit.fromFirestore(doc))
              .toList();
          // Sort locally
          habits.sort((a, b) => b.createdAt.compareTo(a.createdAt));
          return habits;
        });
  }

  // Add a new habit
  Future<String> addHabit(Habit habit) async {
    if (userId == null) throw Exception('User not logged in');
    
    try {
      final docRef = await _firestore.collection('habits').add({
        ...habit.toMap(),
        'userId': userId!,
        'createdAt': FieldValue.serverTimestamp(), // Use server timestamp
      });
      
      return docRef.id;
    } catch (e) {
      print('Error adding habit: $e');
      rethrow;
    }
  }

  // Update an existing habit
  Future<void> updateHabit(String documentId, Habit updatedHabit) async {
    try {
      await _firestore
          .collection('habits')
          .doc(documentId)
          .update({
            ...updatedHabit.toMap(),
            'updatedAt': FieldValue.serverTimestamp(),
          });
    } catch (e) {
      print('Error updating habit: $e');
      rethrow;
    }
  }

  // Delete a habit
  Future<void> deleteHabit(String documentId) async {
    try {
      await _firestore
          .collection('habits')
          .doc(documentId)
          .delete();
    } catch (e) {
      print('Error deleting habit: $e');
      rethrow;
    }
  }

  // Toggle habit completion with proper streak logic
  Future<void> toggleHabitCompletion(String documentId, Habit habit, bool isCompleted) async {
    try {
      final now = DateTime.now();
      final lastCompleted = habit.lastCompleted;
      int newStreak = habit.streak;
      
      // Calculate streak based on completion
      if (isCompleted) {
        // Check if habit was completed yesterday (for streak continuity)
        if (lastCompleted != null) {
          final yesterday = DateTime(now.year, now.month, now.day - 1);
          if (lastCompleted.year == yesterday.year &&
              lastCompleted.month == yesterday.month &&
              lastCompleted.day == yesterday.day) {
            newStreak = habit.streak + 1;
          } else if (lastCompleted.year == now.year &&
                     lastCompleted.month == now.month &&
                     lastCompleted.day == now.day) {
            // Already completed today, no change
            newStreak = habit.streak;
          } else {
            // Missed a day, reset streak
            newStreak = 1;
          }
        } else {
          // First time completing
          newStreak = 1;
        }
      } else {
        // Marking as incomplete - don't reset streak, just don't increment
        newStreak = habit.streak;
      }
      
      await _firestore
          .collection('habits')
          .doc(documentId)
          .update({
            'isCompleted': isCompleted,
            'lastCompleted': isCompleted ? now.toIso8601String() : null,
            'streak': newStreak,
            'updatedAt': FieldValue.serverTimestamp(),
          });
    } catch (e) {
      print('Error toggling habit completion: $e');
      rethrow;
    }
  }

  // Get single habit by ID
  Future<Habit?> getHabit(String documentId) async {
    try {
      final doc = await _firestore
          .collection('habits')
          .doc(documentId)
          .get();
      
      if (doc.exists) {
        return Habit.fromFirestore(doc);
      }
      return null;
    } catch (e) {
      print('Error getting habit: $e');
      return null;
    }
  }
}