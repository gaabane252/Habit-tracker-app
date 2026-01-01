import 'package:flutter/material.dart';
import 'package:habit_tracker/models/habit.dart';
import 'package:habit_tracker/services/notification_service.dart';
import 'package:permission_handler/permission_handler.dart';

class CreateHabitScreen extends StatefulWidget {
  const CreateHabitScreen({super.key});

  @override
  State<CreateHabitScreen> createState() => _CreateHabitScreenState();
}

class _CreateHabitScreenState extends State<CreateHabitScreen> {
  final _formKey = GlobalKey<FormState>();

  late TextEditingController _titleController;
  late String _frequency;
  late bool _reminderEnabled;
  bool _isEditing = false;
  bool _isSaving = false;

  Habit? _habitToEdit;
  TimeOfDay? _selectedTime;

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController();
    _frequency = 'Daily';
    _reminderEnabled = false;
    _selectedTime = null;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();

    final args = ModalRoute.of(context)?.settings.arguments;
    if (args != null && args is Habit && !_isEditing) {
      _habitToEdit = args;
      _isEditing = true;

      _titleController.text = args.title;
      _frequency = args.frequency;
      _reminderEnabled = args.reminderEnabled;
      
      // Restore reminder time if exists
      if (args.reminderTime != null) {
        final time = args.reminderTime!;
        _selectedTime = TimeOfDay(hour: time.hour, minute: time.minute);
      }
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    super.dispose();
  }

  String? _validateTitle(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Please enter a habit title';
    }
    if (value.trim().length < 3) {
      return 'Habit title must be at least 3 characters';
    }
    return null;
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _selectedTime ?? TimeOfDay.now(),
    );

    if (picked != null) {
      setState(() {
        _selectedTime = picked;
        // ✅ FIX: Auto-enable reminder when time is picked
        _reminderEnabled = true;
      });
    }
  }

  Future<void> _saveHabit() async {
    // ✅ FIX: Validate form first
    if (!_formKey.currentState!.validate()) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please enter a habit title'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    // ✅ FIX: Check if reminder is enabled but no time selected
    if (_reminderEnabled && _selectedTime == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select a time for reminder'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    setState(() => _isSaving = true);

    // Create DateTime for reminder time if selected
    DateTime? reminderDateTime;
    if (_reminderEnabled && _selectedTime != null) {
      final now = DateTime.now();
      reminderDateTime = DateTime(
        now.year,
        now.month,
        now.day,
        _selectedTime!.hour,
        _selectedTime!.minute,
      );
    }

    // Create Habit object
    final habit = Habit(
      id: _habitToEdit?.id,
      title: _titleController.text.trim(),
      frequency: _frequency,
      reminderEnabled: _reminderEnabled,
      reminderTime: reminderDateTime,
      createdAt: _habitToEdit?.createdAt ?? DateTime.now(),
      isCompleted: _habitToEdit?.isCompleted ?? false,
      lastCompleted: _habitToEdit?.lastCompleted,
      streak: _habitToEdit?.streak ?? 0,
      documentId: _habitToEdit?.documentId,
    );

    // Schedule notification if reminder is enabled
    if (_reminderEnabled && _selectedTime != null) {
      try {
        // Generate a unique ID for the notification based on habit
        // final notificationId = habit.id.hashCode;
        final notificationId = DateTime.now().millisecondsSinceEpoch.remainder(100000);

        
        // Cancel any existing notification for this habit
        NotificationService.cancelNotification(notificationId);
        
        // Schedule daily notification
       await NotificationService.scheduleDailyNotification(
        id: notificationId,

          title: 'Habit Reminder 🔔',
          body: 'Time to complete: "${habit.title}"',
          time: _selectedTime!,
          payload: habit.id,
        );
        
        print('🎯 Notification scheduled for habit: ${habit.title}');
        print('⏰ Time: ${_selectedTime!.format(context)}');
        print('🆔 Notification ID: $notificationId');
      } catch (e) {
        print('❌ Failed to schedule notification: $e');
        
        // ✅ ADDED: Check if it's a permission error
        final errorMessage = e.toString();
        if (errorMessage.contains('exact_alarms_not_permitted') ||
            errorMessage.contains('SCHEDULE_EXACT_ALARM') ||
            errorMessage.contains('permission')) {
          
          // Show user-friendly permission error
          if (context.mounted) {
            await _showPermissionErrorDialog(context, errorMessage);
          }
        } else {
          // Show generic error
          if (context.mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('Habit saved but notification failed: ${e.toString()}'),
                backgroundColor: Colors.orange,
                duration: const Duration(seconds: 5),
                action: SnackBarAction(
                  label: 'Settings',
                  textColor: Colors.white,
                  onPressed: () {
                    openAppSettings();
                  },
                ),
              ),
            );
          }
        }
      }
    }

    // Return to HomeScreen with the habit
    if (context.mounted) {
      setState(() => _isSaving = false);
      Navigator.pop(context, habit);
    }
  }

  // ✅ ADD: Show permission error dialog
  Future<void> _showPermissionErrorDialog(BuildContext context, String error) async {
    return showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Row(
            children: [
              Icon(Icons.notifications_active, color: Colors.orange),
              SizedBox(width: 8),
              Text('Permission Required'),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'To set habit reminders, you need to grant alarm permissions:',
                style: TextStyle(fontSize: 14),
              ),
              const SizedBox(height: 16),
              _buildPermissionStep(1, 'Go to your phone\'s Settings'),
              _buildPermissionStep(2, 'Find "Habit Tracker" in Apps'),
              _buildPermissionStep(3, 'Tap "Permissions"'),
              _buildPermissionStep(4, 'Enable "Alarms & reminders"'),
              _buildPermissionStep(5, 'Enable "Allow exact alarms"'),
              const SizedBox(height: 16),
              Text(
                'Error: ${error.contains("null") ? "Exact alarm permission not granted" : error}',
                style: const TextStyle(
                  fontSize: 12,
                  color: Colors.grey,
                  fontStyle: FontStyle.italic,
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(context);
                openAppSettings();
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF7C3AED),
              ),
              child: const Text('Open Settings'),
            ),
          ],
        );
      },
    );
  }

  // ✅ ADD: Helper to build permission steps
  Widget _buildPermissionStep(int number, String text) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 24,
            height: 24,
            decoration: BoxDecoration(
              color: const Color(0xFF7C3AED),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Center(
              child: Text(
                '$number',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(fontSize: 14),
            ),
          ),
        ],
      ),
    );
  }

  void _showDeleteDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Habit'),
        content: const Text(
          'Are you sure you want to delete this habit? This action cannot be undone.',
        ),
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
              Navigator.pop(context);
              Navigator.pop(context, {
                'action': 'delete',
                'habit': _habitToEdit,
              });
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditing ? 'Edit Habit' : 'New Habit'),
        actions: _isEditing
            ? [
                IconButton(
                  onPressed: _showDeleteDialog,
                  icon: const Icon(Icons.delete_outline),
                ),
              ]
            : null,
      ),
      body: Stack(
        children: [
          SingleChildScrollView(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _isEditing
                          ? 'Edit your habit'
                          : 'What do you want to achieve?',
                      style:
                          Theme.of(context).textTheme.headlineSmall?.copyWith(
                                fontWeight: FontWeight.w700,
                                color: const Color(0xFF0F172A),
                              ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      _isEditing
                          ? 'Update your habit details'
                          : 'Define your habit clearly to stay motivated',
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            color: const Color(0xFF64748B),
                          ),
                    ),
                    const SizedBox(height: 32),

                    // TITLE INPUT - FIXED: Auto-validate on save
                    TextFormField(
                      controller: _titleController,
                      maxLines: 2,
                      autovalidateMode: AutovalidateMode.onUserInteraction,
                      validator: _validateTitle,
                      decoration: InputDecoration(
                        hintText: 'e.g., Read 20 pages',
                        filled: true,
                        fillColor: Colors.white,
                        contentPadding: const EdgeInsets.all(16),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: const BorderSide(color: Color(0xFF7C3AED), width: 2),
                        ),
                      ),
                    ),

                    const SizedBox(height: 40),

                    // FREQUENCY SELECTION
                    Text(
                      'Frequency',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(child: _buildFrequencyChip('Daily')),
                        const SizedBox(width: 12),
                        Expanded(child: _buildFrequencyChip('Weekly')),
                        const SizedBox(width: 12),
                        Expanded(child: _buildFrequencyChip('Monthly')),
                      ],
                    ),

                    const SizedBox(height: 40),

                    // REMINDER TOGGLE - Now properly linked with time picker
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Enable Reminder'),
                      subtitle: Text(
                        _reminderEnabled && _selectedTime != null
                            ? 'Reminder set for ${_selectedTime!.format(context)}'
                            : 'Get notified to complete your habit',
                      ),
                      value: _reminderEnabled,
                      onChanged: (v) {
                        setState(() {
                          _reminderEnabled = v;
                          // Clear time if reminder is disabled
                          if (!v) {
                            _selectedTime = null;
                          }
                        });
                      },
                    ),

                    // TIME PICKER - Now shows clear visual feedback
                    if (_reminderEnabled) ...[
                      const SizedBox(height: 16),
                      Container(
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: const Color(0xFF7C3AED),
                            width: 2,
                          ),
                        ),
                        child: ListTile(
                          contentPadding: const EdgeInsets.symmetric(
                              horizontal: 16, vertical: 8),
                          leading: const Icon(Icons.access_time,
                              color: Color(0xFF7C3AED)),
                          title: const Text(
                            'Reminder Time',
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                              color: Color(0xFF0F172A),
                            ),
                          ),
                          subtitle: Text(
                            _selectedTime == null
                                ? 'Tap to select time'
                                : 'Set for ${_selectedTime!.format(context)}',
                            style: TextStyle(
                              color: _selectedTime == null
                                  ? const Color(0xFF64748B)
                                  : const Color(0xFF7C3AED),
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          trailing: _selectedTime == null
                              ? const Icon(Icons.arrow_forward_ios,
                                  size: 16, color: Color(0xFF64748B))
                              : IconButton(
                                  icon: const Icon(Icons.clear,
                                      color: Color(0xFFEF4444)),
                                  onPressed: () {
                                    setState(() {
                                      _selectedTime = null;
                                      _reminderEnabled = false;
                                    });
                                  },
                                ),
                          onTap: _pickTime,
                        ),
                      ),
                      const SizedBox(height: 8),
                      if (_selectedTime == null)
                        const Padding(
                          padding: EdgeInsets.symmetric(horizontal: 8),
                          child: Text(
                            'Please select a time for your reminder',
                            style: TextStyle(
                              color: Color(0xFFF59E0B),
                              fontSize: 12,
                            ),
                          ),
                        ),
                    ],

                    const SizedBox(height: 60),

                    // CREATE BUTTON - Shows validation errors clearly
                    SizedBox(
                      width: double.infinity,
                      height: 56,
                      child: ElevatedButton(
                        onPressed: _isSaving ? null : _saveHabit,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF7C3AED),
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: _isSaving
                            ? const SizedBox(
                                height: 24,
                                width: 24,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  valueColor:
                                      AlwaysStoppedAnimation(Colors.white),
                                ),
                              )
                            : Text(
                                _isEditing ? 'Update Habit' : 'Create Habit',
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          
          // Loading overlay
          if (_isSaving)
            Container(
              color: Colors.black.withOpacity(0.3),
              child: const Center(
                child: CircularProgressIndicator(),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildFrequencyChip(String label) {
    final isSelected = _frequency == label;

    return GestureDetector(
      onTap: () => setState(() => _frequency = label),
      child: Container(
        height: 100,
        decoration: BoxDecoration(
          color: isSelected ? const Color(0xFF7C3AED) : Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected
                ? const Color(0xFF7C3AED)
                : const Color(0xFFE2E8F0),
            width: 2,
          ),
        ),
        child: Center(
          child: Text(
            label,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: isSelected ? Colors.white : const Color(0xFF0F172A),
            ),
          ),
        ),
      ),
    );
  }
}