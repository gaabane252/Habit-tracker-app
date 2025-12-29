import 'package:flutter/material.dart';
import 'package:habit_tracker/services/notification_service.dart';
import 'package:provider/provider.dart';
import 'package:habit_tracker/services/auth_service.dart';
import 'package:habit_tracker/services/habit_service.dart';
import 'package:habit_tracker/models/habit.dart';
import 'package:habit_tracker/screens/settings_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  _HomeScreenState createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late HabitService _habitService;

  @override
  void initState() {
    super.initState();
    _habitService = HabitService();
  }

  void _addHabit(Habit habit) async {
    try {
      await _habitService.addHabit(habit);
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to add habit: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  void _updateHabit(String documentId, Habit updatedHabit) async {
    try {
      await _habitService.updateHabit(documentId, updatedHabit);
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to update habit: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  void _deleteHabit(String documentId) async {
    try {
      await _habitService.deleteHabit(documentId);
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to delete habit: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  void _toggleHabitCompletion(String documentId, Habit habit, bool isCompleted) async {
    try {
      await _habitService.toggleHabitCompletion(documentId, habit, isCompleted);
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to update habit: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final authService = Provider.of<AuthService>(context);
    final userName = authService.userName ?? 'User';

    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Hello, ${userName.capitalize()}',
          style: const TextStyle(
            fontWeight: FontWeight.w600,
          ),
        ),
        actions: [
          IconButton(
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const SettingsScreen(),
                ),
              );
            },
            icon: const Icon(Icons.settings),
            tooltip: 'Settings',
          ),
          IconButton(
            onPressed: () {
              authService.logout();
              Navigator.pushReplacementNamed(context, '/login');
            },
            icon: const Icon(Icons.logout),
            tooltip: 'Logout',
          ),

          IconButton(
          onPressed: () async {
            print('=== TEST NOTIFICATION BUTTON PRESSED ===');
            try {
              await NotificationService.showTestNotification();
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Test notification sent! Check your device.'),
                  backgroundColor: Colors.green,
                ),
              );
            } catch (e) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('Error: $e'),
                  backgroundColor: Colors.red,
                ),
              );
            }
          },
          icon: const Icon(Icons.notifications_active),
          tooltip: 'Test Notifications',
        ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              _getFormattedDate(),
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                color: const Color(0xFF64748B),
              ),
            ),
            const SizedBox(height: 24),
            
            // Today's progress summary
            StreamBuilder<List<Habit>>(
              stream: _habitService.habitsStreamSimple, // Use the simple stream to avoid index error
              builder: (context, snapshot) {
                if (snapshot.hasData && snapshot.data!.isNotEmpty) {
                  return _buildProgressSummary(snapshot.data!);
                }
                return const SizedBox.shrink();
              },
            ),
            
            // Habits list
            Expanded(
              child: StreamBuilder<List<Habit>>(
                stream: _habitService.habitsStreamSimple, // Use the simple stream to avoid index error
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  
                  if (snapshot.hasError) {
                    return Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(
                            Icons.error_outline,
                            size: 64,
                            color: Color(0xFFEF4444),
                          ),
                          const SizedBox(height: 16),
                          Text(
                            'Error loading habits',
                            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                              color: const Color(0xFFEF4444),
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            '${snapshot.error}',
                            style: const TextStyle(color: Color(0xFF64748B)),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 16),
                          ElevatedButton(
                            onPressed: () => setState(() {}),
                            child: const Text('Retry'),
                          ),
                        ],
                      ),
                    );
                  }
                  
                  final habits = snapshot.data ?? [];
                  
                  if (habits.isEmpty) {
                    return Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Container(
                            width: 120,
                            height: 120,
                            decoration: BoxDecoration(
                              color: const Color(0xFFF1F5F9),
                              borderRadius: BorderRadius.circular(60),
                            ),
                            child: const Icon(
                              Icons.track_changes_outlined,
                              size: 48,
                              color: Color(0xFF64748B),
                            ),
                          ),
                          const SizedBox(height: 24),
                          Text(
                            'No habits yet',
                            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                              fontWeight: FontWeight.w600,
                              color: const Color(0xFF0F172A),
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            "Let's start your journey!",
                            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                              color: const Color(0xFF64748B),
                            ),
                          ),
                          const SizedBox(height: 24),
                          ElevatedButton(
                            onPressed: () async {
                              final result = await Navigator.pushNamed(context, '/create-habit');
                              if (result != null && result is Habit) {
                                _addHabit(result);
                              }
                            },
                            child: const Text('Create Your First Habit'),
                          ),
                        ],
                      ),
                    );
                  }
                  
                  return ListView.builder(
                    itemCount: habits.length,
                    itemBuilder: (context, index) {
                      final habit = habits[index];
                      return _buildHabitCard(habit, index);
                    },
                  );
                },
              ),
            ),
            
            const SizedBox(height: 16),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () async {
          final result = await Navigator.pushNamed(context, '/create-habit');
          if (result != null && result is Habit) {
            _addHabit(result);
          }
        },
        icon: const Icon(Icons.add),
        label: const Text('New Habit'),
        backgroundColor: const Color(0xFF7C3AED),
      ),
    );
  }

  Widget _buildProgressSummary(List<Habit> habits) {
    final completedCount = habits.where((h) => h.isCompleted).length;
    final totalCount = habits.length;
    final percentage = totalCount > 0 ? (completedCount / totalCount) : 0;

    return Container(
      margin: EdgeInsets.only(bottom: 24),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color.fromARGB(255, 158, 24, 211),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Row(
        children: [
          CircularProgressIndicator(
            value: percentage.toDouble(),
            backgroundColor: const Color(0xFFE2E8F0),
            valueColor: AlwaysStoppedAnimation<Color>(
              percentage >= 0.7 ? const Color(0xFF10B981) : 
              percentage >= 0.4 ? const Color(0xFFF59E0B) : 
              const Color(0xFFEF4444),
            ),
            strokeWidth: 8,
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Today\'s Progress',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                    color: const Color(0xFF0F172A),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '$completedCount of $totalCount habits completed',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: const Color.fromARGB(255, 205, 222, 247),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${(percentage * 100).toStringAsFixed(0)}% done',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: const Color.fromARGB(255, 225, 224, 226),
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHabitCard(Habit habit, int index) {
    final streakText = habit.streak > 0 ? '🔥 ${habit.streak} day streak' : '';
    
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            // Habit Icon with completion indicator
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: habit.isCompleted 
                  ? const Color(0xFF10B981).withOpacity(0.1)
                  : const Color(0xFFF1F5F9),
                borderRadius: BorderRadius.circular(12),
                border: habit.isCompleted 
                  ? Border.all(color: const Color(0xFF10B981), width: 2)
                  : null,
              ),
              child: Icon(
                _getHabitIcon(habit.title),
                color: habit.isCompleted 
                  ? const Color(0xFF10B981)
                  : const Color(0xFF7C3AED),
              ),
            ),
            const SizedBox(width: 16),
            
            // Habit Details
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          habit.title,
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            fontSize: 16,
                            decoration: habit.isCompleted 
                              ? TextDecoration.lineThrough 
                              : TextDecoration.none,
                            color: habit.isCompleted 
                              ? const Color(0xFF94A3B8)
                              : const Color(0xFF0F172A),
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      _buildFrequencyBadge(habit.frequency),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${habit.frequency} • ${habit.reminderEnabled ? 'Reminders On' : 'No Reminders'}',
                    style: TextStyle(
                      color: const Color(0xFF64748B),
                      fontSize: 14,
                      decoration: habit.isCompleted 
                        ? TextDecoration.lineThrough 
                        : TextDecoration.none,
                    ),
                  ),
                  if (streakText.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      streakText,
                      style: const TextStyle(
                        color: Color(0xFFF59E0B),
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            
            // Actions
            PopupMenuButton<String>(
              itemBuilder: (context) => [
                PopupMenuItem(
                  value: 'complete',
                  child: Row(
                    children: [
                      Icon(
                        habit.isCompleted ? Icons.undo : Icons.check_circle,
                        color: habit.isCompleted 
                          ? const Color(0xFFF59E0B)
                          : const Color(0xFF10B981),
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        habit.isCompleted ? 'Mark Incomplete' : 'Mark Complete',
                        style: const TextStyle(fontSize: 14),
                      ),
                    ],
                  ),
                ),
                PopupMenuItem(
                  value: 'edit',
                  child: Row(
                    children: [
                      const Icon(Icons.edit, color: Color(0xFF3B82F6), size: 20),
                      const SizedBox(width: 8),
                      const Text('Edit', style: TextStyle(fontSize: 14)),
                    ],
                  ),
                ),
                PopupMenuItem(
                  value: 'delete',
                  child: Row(
                    children: [
                      const Icon(Icons.delete, color: Color(0xFFEF4444), size: 20),
                      const SizedBox(width: 8),
                      const Text('Delete', style: TextStyle(fontSize: 14)),
                    ],
                  ),
                ),
              ],
              onSelected: (value) {
                if (value == 'complete') {
                  if (habit.documentId != null) {
                    _toggleHabitCompletion(habit.documentId!, habit, !habit.isCompleted);
                  }
                } else if (value == 'edit') {
                  _editHabit(habit);
                } else if (value == 'delete') {
                  if (habit.documentId != null) {
                    _showDeleteDialog(habit.documentId!);
                  }
                }
              },
              child: Container(
                padding: const EdgeInsets.all(8),
                child: const Icon(
                  Icons.more_vert,
                  color: Color(0xFF64748B),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFrequencyBadge(String frequency) {
    Color badgeColor;
    switch (frequency.toLowerCase()) {
      case 'daily':
        badgeColor = const Color(0xFF10B981);
      case 'weekly':
        badgeColor = const Color(0xFF3B82F6);
      case 'monthly':
        badgeColor = const Color(0xFF8B5CF6);
      default:
        badgeColor = const Color(0xFF64748B);
    }
    
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: badgeColor.withOpacity(0.1),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        frequency,
        style: TextStyle(
          color: badgeColor,
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  void _editHabit(Habit habit) async {
    final result = await Navigator.pushNamed(
      context,
      '/create-habit',
      arguments: habit,
    );
    
    if (result != null && result is Habit) {
      if (habit.documentId != null) {
        _updateHabit(habit.documentId!, result);
      }
    }
  }

  void _showDeleteDialog(String documentId) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Habit'),
        content: const Text('Are you sure you want to delete this habit? This action cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text(
              'Cancel',
              style: TextStyle(color: Color(0xFF64748B)),
            ),
          ),
          TextButton(
            onPressed: () {
              _deleteHabit(documentId);
              Navigator.pop(context);
            },
            child: const Text(
              'Delete',
              style: TextStyle(color: Color(0xFFEF4444)),
            ),
          ),
        ],
      ),
    );
  }

  IconData _getHabitIcon(String title) {
    final lowerTitle = title.toLowerCase();
    if (lowerTitle.contains('read')) return Icons.menu_book_outlined;
    if (lowerTitle.contains('workout') || lowerTitle.contains('exercise')) 
      return Icons.fitness_center_outlined;
    if (lowerTitle.contains('meditate')) return Icons.self_improvement_outlined;
    if (lowerTitle.contains('water') || lowerTitle.contains('drink')) 
      return Icons.water_drop_outlined;
    if (lowerTitle.contains('sleep') || lowerTitle.contains('bed')) 
      return Icons.bedtime_outlined;
    if (lowerTitle.contains('study') || lowerTitle.contains('learn')) 
      return Icons.school_outlined;
    if (lowerTitle.contains('journal')) return Icons.edit_note_outlined;
    if (lowerTitle.contains('walk')) return Icons.directions_walk_outlined;
    return Icons.check_circle_outline;
  }

  String _getFormattedDate() {
    final now = DateTime.now();
    return '${_getWeekday(now.weekday)}, ${_getMonth(now.month)} ${now.day}, ${now.year}';
  }

  String _getWeekday(int weekday) {
    return ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'][weekday - 1];
  }

  String _getMonth(int month) {
    return ['January', 'February', 'March', 'April', 'May', 'June', 'July', 'August', 'September', 'October', 'November', 'December'][month - 1];
  }
}

extension StringExtension on String {
  String capitalize() {
    if (isEmpty) return this;
    return "${this[0].toUpperCase()}${substring(1).toLowerCase()}";
  }
}