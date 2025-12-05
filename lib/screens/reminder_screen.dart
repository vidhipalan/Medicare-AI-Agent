import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../components/primary_button.dart';
import '../services/reminder_service.dart';
import '../services/speech_service.dart';
import '../services/tts_service.dart';
import '../states/med_state.dart';
import 'home_screen.dart';

class ReminderScreen extends StatefulWidget {
  const ReminderScreen({super.key});

  @override
  State<ReminderScreen> createState() => _ReminderScreenState();
}

class _ReminderScreenState extends State<ReminderScreen> {
  Timer? _snoozeTimer;
  String _heardText = '';
  bool _isProcessingVoice = false;

  @override
  void initState() {
    super.initState();
    // Reset any previous confirmation state for this reminder
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final medState = Provider.of<MedState>(context, listen: false);
      final tts = Provider.of<TtsService>(context, listen: false);
      
      // Only speak if this is a new reminder (not already confirmed)
      if (!medState.currentDoseConfirmed) {
        await tts.speak("It's time to take your medicine.");
      }
    });
  }

  @override
  void dispose() {
    _snoozeTimer?.cancel();
    // Stop listening if still active, but don't access context if widget is already disposed
    try {
      final speechService = Provider.of<SpeechService>(context, listen: false);
      if (speechService.isListening) {
        speechService.stopListening();
      }
    } catch (e) {
      // Context might be invalid, ignore
    }
    super.dispose();
  }

  Future<void> _startVoiceListening() async {
    final speechService = Provider.of<SpeechService>(context, listen: false);
    final tts = Provider.of<TtsService>(context, listen: false);

    if (speechService.isListening) {
      await speechService.stopListening();
      return;
    }

    setState(() {
      _heardText = '';
      _isProcessingVoice = false;
    });

    await tts.speak('Listening... Please speak your response.');

    await speechService.startListening(
      onResult: (text) {
        if (!mounted) return;
        setState(() {
          _heardText = text;
        });
      },
      onCommand: (command, scheduleCommand) async {
        if (!mounted) return;

        setState(() {
          _isProcessingVoice = true;
        });

        await Future.delayed(const Duration(milliseconds: 500));
        if (!mounted) return;

        if (!mounted) return;
        
        if (command == null) {
          if (!mounted) return;
          final tts = Provider.of<TtsService>(context, listen: false);
          await tts.speak('I did not understand. Please try again or use the buttons.');
        } else {
          switch (command) {
            case VoiceCommand.confirm:
              await _handleConfirm(context, method: 'Voice');
              break;
            case VoiceCommand.notYet:
              await _handleNotYet(context, method: 'Voice');
              break;
            case VoiceCommand.snooze:
              await _handleSnooze(context, method: 'Voice');
              break;
            case VoiceCommand.schedule:
              // Schedule commands are handled on home screen
              if (!mounted) return;
              final tts = Provider.of<TtsService>(context, listen: false);
              await tts.speak('Please use the home screen to schedule reminders.');
              break;
            case VoiceCommand.unknown:
              if (!mounted) return;
              final tts = Provider.of<TtsService>(context, listen: false);
              await tts.speak(
                'I did not understand. Please try again or use the buttons.',
              );
              break;
          }
        }

        if (mounted) {
          setState(() {
            _isProcessingVoice = false;
            _heardText = '';
          });
        }
      },
    );
  }

  Future<void> _handleConfirm(BuildContext context, {String method = 'Button'}) async {
    final medState = Provider.of<MedState>(context, listen: false);
    final tts = Provider.of<TtsService>(context, listen: false);

    if (medState.hasConfirmedCurrentDose() && medState.currentDoseConfirmedTime != null) {
      final timeString = TimeOfDay.fromDateTime(medState.currentDoseConfirmedTime!).format(context);

      if (!mounted) return;
      final result = await showDialog<bool>(
        context: context,
        builder: (ctx) {
          return AlertDialog(
            title: const Text(
              'Already confirmed',
              style: TextStyle(fontSize: 22),
            ),
            content: Text(
              'You already confirmed this dose earlier at $timeString.\n\nDo you want to update it?',
              style: const TextStyle(fontSize: 20),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(ctx).pop(false),
                child: const Text('Keep Previous', style: TextStyle(fontSize: 20)),
              ),
              TextButton(
                onPressed: () => Navigator.of(ctx).pop(true),
                child: const Text('Update Time', style: TextStyle(fontSize: 20)),
              ),
            ],
          );
        },
      );

      if (result != true) {
        await tts.speak('Keeping your previous confirmation.');
        return;
      }
    }

    medState.confirmCurrentDose(method: 'Reminder screen - $method');
    final now = medState.currentDoseConfirmedTime ?? DateTime.now();
    final timeString = TimeOfDay.fromDateTime(now).format(context);
    await tts.speak('Great! I have logged this medication at $timeString.');

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
          'Medication logged.',
          style: TextStyle(fontSize: 18),
        ),
        duration: Duration(seconds: 3),
      ),
    );
    setState(() {});
  }

  Future<void> _handleNotYet(BuildContext context, {String method = 'Button'}) async {
    if (!mounted) return;
    
    final medState = Provider.of<MedState>(context, listen: false);
    final tts = Provider.of<TtsService>(context, listen: false);
    final reminderService = Provider.of<ReminderService>(context, listen: false);
    final speechService = Provider.of<SpeechService>(context, listen: false);

    // Stop listening before navigating
    if (speechService.isListening) {
      await speechService.stopListening();
    }

    final caregiverAlerted = medState.markPending(method: 'Reminder screen - Not yet ($method)');
    await tts.speak('No problem. I will remind you again soon.');

    // If caregiver alert was triggered, speak it
    if (caregiverAlerted) {
      await Future.delayed(const Duration(milliseconds: 500));
      await tts.speak('Caregiver would be notified (simulation).');
    }

    // Schedule reminder to appear after delay (will trigger even after navigating away)
    reminderService.scheduleReminder(context, seconds: 15);
    
    // Go back to home
    if (mounted) {
      Navigator.of(context).pop();
    }
  }

  Future<void> _handleSnooze(BuildContext context, {String method = 'Button'}) async {
    if (!mounted) return;
    
    final medState = Provider.of<MedState>(context, listen: false);
    final tts = Provider.of<TtsService>(context, listen: false);
    final reminderService = Provider.of<ReminderService>(context, listen: false);
    final speechService = Provider.of<SpeechService>(context, listen: false);

    // Stop listening before navigating
    if (speechService.isListening) {
      await speechService.stopListening();
    }

    final caregiverAlerted = medState.snooze(method: 'Reminder screen - Snooze ($method)');
    await tts.speak('Okay, I will remind you shortly.');

    // If caregiver alert was triggered, speak it
    if (caregiverAlerted) {
      await Future.delayed(const Duration(milliseconds: 500));
      await tts.speak('Caregiver would be notified (simulation).');
    }

    // Schedule reminder to appear after delay (will trigger even after navigating away)
    reminderService.scheduleReminder(context, seconds: 10);
    
    // Go back to home
    if (mounted) {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final medState = Provider.of<MedState>(context);
    final speechService = Provider.of<SpeechService>(context);

    return Scaffold(
      appBar: AppBar(
        centerTitle: true,
        title: const Text(
          'Time to take medication',
          style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
        ),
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
                "It's time to take your medicine.",
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 12),
              const Text(
                'Speak your response or use the buttons below.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 20),
              ),
              const SizedBox(height: 24),
              // Voice listening button
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: speechService.isListening ? Colors.red.shade100 : Colors.grey.shade100,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: speechService.isListening ? Colors.red : Colors.grey.shade300,
                    width: 2,
                  ),
                ),
                child: Column(
                  children: [
                    IconButton(
                      onPressed: _startVoiceListening,
                      icon: Icon(
                        speechService.isListening ? Icons.mic : Icons.mic_none,
                        size: 48,
                        color: speechService.isListening ? Colors.red : Colors.grey,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      speechService.isListening
                          ? 'Listening... Speak now'
                          : 'Tap to speak',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w600,
                        color: speechService.isListening ? Colors.red.shade700 : Colors.grey.shade700,
                      ),
                    ),
                    if (_heardText.isNotEmpty) ...[
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.blue.shade50,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(Icons.hearing, color: Colors.blue, size: 24),
                            const SizedBox(width: 8),
                            Flexible(
                              child: Text(
                                'Heard: $_heardText',
                                style: const TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w500,
                                  color: Colors.blue,
                                ),
                                textAlign: TextAlign.center,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                    if (_isProcessingVoice) ...[
                      const SizedBox(height: 12),
                      const SizedBox(
                        width: 24,
                        height: 24,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 24),
              if (medState.currentDoseConfirmed && medState.currentDoseConfirmedTime != null)
                Column(
                  children: [
                    const Icon(Icons.check_circle, size: 72, color: Colors.green),
                    const SizedBox(height: 8),
                    Text(
                      'Confirmed at ${TimeOfDay.fromDateTime(medState.currentDoseConfirmedTime!).format(context)}',
                      style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 24),
                  ],
                ),
              PrimaryActionButton(
                label: 'I Took It',
                color: Colors.green,
                icon: Icons.check,
                onPressed: () => _handleConfirm(context),
              ),
              const SizedBox(height: 24),
              PrimaryActionButton(
                label: 'Not Yet',
                color: Colors.orange,
                icon: Icons.hourglass_bottom,
                onPressed: () => _handleNotYet(context),
              ),
              const SizedBox(height: 24),
              PrimaryActionButton(
                label: 'Remind Me Later',
                color: Colors.blue,
                icon: Icons.refresh,
                onPressed: () => _handleSnooze(context),
              ),
              const SizedBox(height: 24),
              const Text(
                'Voice commands: "I took it", "Not yet", "Remind me later"\nOr use buttons below.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 18, color: Colors.black54),
              ),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
      ),
    );
  }
}


