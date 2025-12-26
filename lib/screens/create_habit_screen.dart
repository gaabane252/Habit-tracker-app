import 'package:flutter/material.dart';
import 'package:habit_tracker/models/habit.dart';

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

  Habit? _habitToEdit;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();

    // Get habit from Navigator arguments (EDIT)
    final args = ModalRoute.of(context)?.settings.arguments;
    if (args != null && args is Habit && !_isEditing) {
      _habitToEdit = args;
      _isEditing = true;

      _titleController = TextEditingController(text: args.title);
      _frequency = args.frequency;
      _reminderEnabled = args.reminderEnabled;
    } else if (!_isEditing) {
      // NEW HABIT
      _titleController = TextEditingController();
      _frequency = 'Daily';
      _reminderEnabled = false;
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

  void _saveHabit() {
    if (!_formKey.currentState!.validate()) return;

    final habit = Habit(
      documentId: _habitToEdit?.documentId, // ⭐ KEY FIX
      title: _titleController.text.trim(),
      frequency: _frequency,
      reminderEnabled: _reminderEnabled,
      createdAt: _habitToEdit?.createdAt ?? DateTime.now(),
      isCompleted: _habitToEdit?.isCompleted ?? false,
      lastCompleted: _habitToEdit?.lastCompleted,
      streak: _habitToEdit?.streak ?? 0,
    );

    Navigator.pop(context, habit);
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
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _isEditing ? 'Edit your habit' : 'What do you want to achieve?',
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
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

                // TITLE
                TextFormField(
                  controller: _titleController,
                  maxLines: 2,
                  validator: _validateTitle,
                  decoration: InputDecoration(
                    hintText: 'e.g., Read 20 pages',
                    filled: true,
                    fillColor: Colors.white,
                    contentPadding: const EdgeInsets.all(16),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),

                const SizedBox(height: 40),

                // FREQUENCY
                Text(
                  'Frequency',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(child: _buildFrequencyChip('Daily', )),
                    const SizedBox(width: 12),
                    Expanded(child: _buildFrequencyChip('Weekly')),
                    const SizedBox(width: 12),
                    Expanded(child: _buildFrequencyChip('Monthly')),


                    // Expanded( child: _buildFrequencyChip( 'Daily', _frequency == 'Daily', Icons.calendar_today_outlined, ), ), const SizedBox(width: 12), Expanded( child: _buildFrequencyChip( 'Weekly', _frequency == 'Weekly', Icons.date_range_outlined, ), ), const SizedBox(width: 12), Expanded( child: _buildFrequencyChip( 'Monthly', _frequency == 'Monthly', Icons.calendar_month_outlined, ), ), ], ),
                  ],
                ),

                const SizedBox(height: 40),

                // REMINDER
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Enable Reminder'),
                  subtitle:
                      const Text('Get notified to complete your habit'),
                  value: _reminderEnabled,
                  onChanged: (v) {
                    setState(() => _reminderEnabled = v);
                  },
                ),

                const SizedBox(height: 60),

                SizedBox(
                  width: double.infinity,
                  height: 56,
                  child: ElevatedButton(
                    onPressed: _saveHabit,
                    child: Text(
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
            color:
                isSelected ? const Color(0xFF7C3AED) : const Color(0xFFE2E8F0),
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
