import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../components/primary_button.dart';
import '../models/scheduled_reminder.dart';
import '../services/reminder_service.dart';
import '../services/speech_service.dart';
import '../services/tts_service.dart';
import '../states/med_state.dart';
import 'log_screen.dart';
import 'reminder_screen.dart';
import 'caregiver_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  String _heardText = '';
  bool _isListening = false;
  final TextEditingController _scheduleTextController = TextEditingController();
  bool _showTextSchedule = false;
  bool _showAssistantIntro = false;

  Future<void> _startVoiceScheduling(BuildContext context) async {
    final speechService = Provider.of<SpeechService>(context, listen: false);
    final tts = Provider.of<TtsService>(context, listen: false);
    final reminderService = Provider.of<ReminderService>(context, listen: false);

    if (speechService.isListening) {
      await speechService.stopListening();
      return;
    }

    setState(() {
      _heardText = '';
      _isListening = true;
    });

    await tts.speak('Listening... Please say when to remind you. For example, "remind me at 10 AM".');

    await speechService.startListening(
      onResult: (text) {
        if (mounted) {
          setState(() {
            _heardText = text;
          });
        }
      },
      onCommand: (command, scheduleCommand) async {
        if (!mounted) return;

        setState(() {
          _isListening = false;
        });

        if (command == VoiceCommand.schedule && scheduleCommand != null) {
          final reminder = ScheduledReminder(
            medicationName: scheduleCommand.medicationName,
            hour: scheduleCommand.hour,
            minute: scheduleCommand.minute,
            isDaily: scheduleCommand.isDaily,
            createdAt: DateTime.now(),
          );

          reminderService.scheduleDailyReminder(context, reminder);

          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(
                  'Scheduled: ${reminder.medicationName} at ${reminder.timeString}${reminder.isDaily ? " (daily)" : ""}',
                  style: const TextStyle(fontSize: 18),
                ),
                duration: const Duration(seconds: 3),
              ),
            );
          }
        } else {
          // Show what was heard for debugging
          final heardMessage = _heardText.isNotEmpty 
              ? 'I heard: "$_heardText". I did not understand the schedule. Please try saying "remind me at 10 AM" or use the text input.'
              : 'I did not understand the schedule. Please try saying "remind me at 10 AM" or use the text input.';
          await tts.speak(heardMessage);
          if (mounted && _heardText.isNotEmpty) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(
                  'Heard: "$_heardText"\nTry: "remind me at 10 AM" or use text input',
                  style: const TextStyle(fontSize: 16),
                ),
                duration: const Duration(seconds: 4),
              ),
            );
          }
        }

        if (mounted) {
          setState(() {
            _heardText = '';
          });
        }
      },
    );
  }

  void _scheduleFromText(BuildContext context) {
    final text = _scheduleTextController.text.trim();
    if (text.isEmpty) return;

    final reminderService = Provider.of<ReminderService>(context, listen: false);
    final tts = Provider.of<TtsService>(context, listen: false);
    final medState = Provider.of<MedState>(context, listen: false);

    // Parse the text input (simple format: "10 AM" or "daily at 10 AM")
    final scheduleCmd = _parseTextSchedule(text);
    if (scheduleCmd != null) {
      final reminder = ScheduledReminder(
        medicationName: scheduleCmd.medicationName,
        hour: scheduleCmd.hour,
        minute: scheduleCmd.minute,
        isDaily: scheduleCmd.isDaily,
        createdAt: DateTime.now(),
      );

      reminderService.scheduleDailyReminder(context, reminder);
      _scheduleTextController.clear();
      setState(() {
        _showTextSchedule = false;
      });
    } else {
      tts.speak('I did not understand. Please use format like "10 AM" or "daily at 10 AM".');
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Format: "10 AM" or "daily at 10 AM"',
            style: TextStyle(fontSize: 18),
          ),
          duration: Duration(seconds: 3),
        ),
      );
    }
  }

  ScheduleCommand? _parseTextSchedule(String text) {
    final lowerText = text.toLowerCase();
    
    String medicationName = 'Blood Pressure Pill';
    bool isDaily = lowerText.contains('daily') || lowerText.contains('every day');
    
    // Extract time (e.g., "10AM", "10:00 AM", "10 am", "2:30 PM")
    int hour = 10;
    int minute = 0;

    // Match patterns like "10AM", "10 AM", "10:00 AM", "10:30 PM", "3:02 PM", "3 02 PM", "10:44 p.m."
    // Handle both "PM" and "p.m." formats (speech recognition may add periods)
    // First try with minutes (colon or space)
    final timePatternWithMinutes = RegExp(r'(\d{1,2})(?::|\s+)(\d{2})\s*(a\.?m\.?|p\.?m\.?)', caseSensitive: false);
    final timeMatchWithMinutes = timePatternWithMinutes.firstMatch(lowerText);
    
    if (timeMatchWithMinutes != null) {
      hour = int.parse(timeMatchWithMinutes.group(1)!);
      minute = int.parse(timeMatchWithMinutes.group(2)!);
      // Normalize period: remove periods and convert to lowercase (e.g., "p.m." -> "pm")
      final period = timeMatchWithMinutes.group(3)!.toLowerCase().replaceAll('.', '');
      
      // Convert to 24-hour format
      if (period == 'pm' && hour != 12) {
        hour += 12;
      } else if (period == 'am' && hour == 12) {
        hour = 0;
      }
      
      return ScheduleCommand(
        medicationName: medicationName,
        hour: hour,
        minute: minute,
        isDaily: isDaily,
      );
    } else {
      // Try to find just a number followed by am/pm (no minutes)
      // Handle both "PM" and "p.m." formats
      final simplePattern = RegExp(r'(\d{1,2})\s*(a\.?m\.?|p\.?m\.?)', caseSensitive: false);
      final simpleMatch = simplePattern.firstMatch(lowerText);
      if (simpleMatch != null) {
        hour = int.parse(simpleMatch.group(1)!);
        // Normalize period: remove periods and convert to lowercase
        final period = simpleMatch.group(2)!.toLowerCase().replaceAll('.', '');
        if (period == 'pm' && hour != 12) {
          hour += 12;
        } else if (period == 'am' && hour == 12) {
          hour = 0;
        }
        
        return ScheduleCommand(
          medicationName: medicationName,
          hour: hour,
          minute: minute,
          isDaily: isDaily,
        );
      }
    }
    
    return null;
  }

  void _showLoginDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          title: const Text(
            'Caregiver Login',
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
          ),
          content: const Text(
            'Login as a caregiver to view all medication logs and patient activity.',
            style: TextStyle(fontSize: 18),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text(
                'Cancel',
                style: TextStyle(fontSize: 18),
              ),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.of(ctx).pop();
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => const CaregiverScreen(),
                  ),
                );
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.blue,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 12,
                ),
              ),
              child: const Text(
                'Login',
                style: TextStyle(fontSize: 18),
              ),
            ),
          ],
        );
      },
    );
  }

  @override
  void dispose() {
    _scheduleTextController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tts = Provider.of<TtsService>(context, listen: false);
    final medState = Provider.of<MedState>(context, listen: false);
    final reminderService = Provider.of<ReminderService>(context, listen: false);
    final speechService = Provider.of<SpeechService>(context);

    return Scaffold(
      appBar: AppBar(
        centerTitle: true,
        title: const Text(
          'Medication Assistant',
          style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.login, size: 28),
            tooltip: 'Login as Caregiver',
            onPressed: () => _showLoginDialog(context),
          ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
              const SizedBox(height: 16),
              const Text(
                'Tap a button to try the assistant.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 22),
              ),
              const SizedBox(height: 32),
              PrimaryActionButton(
                label: 'Start Assistant',
                color: Colors.blue,
                icon: Icons.play_arrow,
                onPressed: () async {
                  setState(() {
                    _showAssistantIntro = true;
                  });
                  await tts.speak("Hello! I'm your Medication Assistant.");
                },
              ),
              if (_showAssistantIntro) ...[
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: Colors.blue.shade50,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.blue, width: 2),
                  ),
                  child: Column(
                    children: [
                      const Icon(Icons.medical_services, size: 48, color: Colors.blue),
                      const SizedBox(height: 12),
                      Text(
                        "Hello! I'm your Medication Assistant.",
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w600,
                          color: Colors.blue.shade900,
                        ),
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'I can help you remember your medication. Use the buttons below to schedule reminders or trigger a reminder now.',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 18, color: Colors.black87),
                      ),
                      const SizedBox(height: 12),
                      ElevatedButton(
                        onPressed: () {
                          setState(() {
                            _showAssistantIntro = false;
                          });
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.blue,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 24,
                            vertical: 12,
                          ),
                        ),
                        child: const Text(
                          'Got it',
                          style: TextStyle(fontSize: 18, color: Colors.white),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 24),
              const Text(
                'Live Demo',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 16),
              PrimaryActionButton(
                label: 'Trigger Reminder',
                color: Colors.green,
                icon: Icons.notifications_active,
                onPressed: () {
                  reminderService.triggerReminder(context);
                },
              ),
              PrimaryActionButton(
                label: 'Schedule Reminder (Text)',
                color: Colors.purple,
                icon: Icons.edit,
                onPressed: () {
                  setState(() {
                    _showTextSchedule = !_showTextSchedule;
                  });
                },
              ),
              if (_showTextSchedule) ...[
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.blue.shade50,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.blue, width: 2),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Text(
                        'Enter time (e.g., "10 AM", "3:02 PM", or "daily at 10 AM")',
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: _scheduleTextController,
                        style: const TextStyle(fontSize: 20),
                        decoration: InputDecoration(
                          hintText: 'Example: 10 AM, 3:02 PM, or daily at 2:30 PM',
                          hintStyle: const TextStyle(fontSize: 18),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 16,
                          ),
                        ),
                        textInputAction: TextInputAction.done,
                        onSubmitted: (_) => _scheduleFromText(context),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: ElevatedButton(
                              onPressed: () => _scheduleFromText(context),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.green,
                                padding: const EdgeInsets.symmetric(vertical: 16),
                                textStyle: const TextStyle(fontSize: 20),
                              ),
                              child: const Text('Schedule'),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: ElevatedButton(
                              onPressed: () {
                                setState(() {
                                  _showTextSchedule = false;
                                  _scheduleTextController.clear();
                                });
                              },
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.grey,
                                padding: const EdgeInsets.symmetric(vertical: 16),
                                textStyle: const TextStyle(fontSize: 20),
                              ),
                              child: const Text('Cancel'),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 16),
              PrimaryActionButton(
                label: 'Schedule Reminder (Voice)',
                color: Colors.teal,
                icon: Icons.mic,
                onPressed: () => _startVoiceScheduling(context),
              ),
              if (_isListening || _heardText.isNotEmpty) ...[
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: _isListening ? Colors.red.shade50 : Colors.blue.shade50,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: _isListening ? Colors.red : Colors.blue,
                      width: 2,
                    ),
                  ),
                  child: Column(
                    children: [
                      if (_isListening)
                        const Text(
                          'Listening... Speak your schedule',
                          style: TextStyle(fontSize: 20, fontWeight: FontWeight.w600),
                        ),
                      if (_heardText.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        Text(
                          'Heard: $_heardText',
                          style: const TextStyle(fontSize: 18),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ],
                  ),
                ),
              ],
              if (medState.scheduledReminders.isNotEmpty) ...[
                const SizedBox(height: 24),
                const Text(
                  'Scheduled Reminders:',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                ...medState.scheduledReminders.map((reminder) => Card(
                  margin: const EdgeInsets.only(bottom: 8),
                  child: ListTile(
                    title: Text(
                      reminder.medicationName,
                      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
                    ),
                    subtitle: Text(
                      reminder.isDaily 
                        ? 'Daily at ${reminder.timeString}'
                        : 'One-time at ${reminder.timeString}',
                      style: const TextStyle(fontSize: 16),
                    ),
                    trailing: IconButton(
                      icon: const Icon(Icons.delete, size: 28),
                      color: Colors.red,
                      onPressed: () {
                        medState.removeScheduledReminder(reminder);
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              'Removed: ${reminder.medicationName} at ${reminder.timeString}',
                              style: const TextStyle(fontSize: 18),
                            ),
                            duration: const Duration(seconds: 2),
                          ),
                        );
                      },
                    ),
                  ),
                )),
              ],
              const SizedBox(height: 24),
              PrimaryActionButton(
                label: 'View Log',
                color: Colors.grey.shade800,
                icon: Icons.list_alt,
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => const LogScreen(),
                    ),
                  );
                },
              ),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
      ),
    );
  }
}


