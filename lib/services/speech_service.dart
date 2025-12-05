import 'package:flutter/foundation.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;

enum VoiceCommand {
  confirm, // "I took it", "yes"
  notYet, // "not yet"
  snooze, // "remind me later", "snooze"
  schedule, // "remind me at 10AM", "schedule reminder"
  unknown,
}

class ScheduleCommand {
  ScheduleCommand({
    required this.medicationName,
    required this.hour,
    required this.minute,
    required this.isDaily,
  });

  final String medicationName;
  final int hour;
  final int minute;
  final bool isDaily;
}

class SpeechService extends ChangeNotifier {
  final stt.SpeechToText _speech = stt.SpeechToText();
  bool _isInitialized = false;
  bool _isListening = false;
  String _lastHeard = '';

  bool get isListening => _isListening;
  String get lastHeard => _lastHeard;

  Future<bool> initialize() async {
    if (_isInitialized) return true;

    final available = await _speech.initialize(
      onError: (error) {
        _isListening = false;
        notifyListeners();
      },
      onStatus: (status) {
        if (status == 'done' || status == 'notListening') {
          _isListening = false;
          notifyListeners();
        }
      },
    );

    _isInitialized = available;
    return available;
  }

  ScheduleCommand? _lastScheduleCommand;

  ScheduleCommand? get lastScheduleCommand => _lastScheduleCommand;

  Future<void> startListening({
    required Function(String text) onResult,
    required Function(VoiceCommand? command, ScheduleCommand? scheduleCommand) onCommand,
  }) async {
    if (!_isInitialized) {
      final initialized = await initialize();
      if (!initialized) {
        onCommand(VoiceCommand.unknown, null);
        return;
      }
    }

    if (_isListening) {
      await stopListening();
    }

    _isListening = true;
    _lastHeard = '';
    notifyListeners();

    await _speech.listen(
      onResult: (result) {
        _lastHeard = result.recognizedWords.toLowerCase().trim();
        onResult(_lastHeard);

        if (result.finalResult) {
          final parseResult = _parseCommand(_lastHeard);
          onCommand(parseResult.command, parseResult.scheduleCommand);
          _isListening = false;
          notifyListeners();
        }
      },
      listenFor: const Duration(seconds: 30), // Increased for longer speech
      pauseFor: const Duration(seconds: 5), // Increased pause time
      partialResults: true,
      localeId: 'en_US',
      cancelOnError: true,
    );
  }

  Future<void> stopListening() async {
    if (_isListening) {
      await _speech.stop();
      _isListening = false;
      notifyListeners();
    }
  }

  _ParseResult _parseCommand(String text) {
    final lowerText = text.toLowerCase();

    // Schedule commands: "remind me at 10AM", "remind me at 3:02 PM", "remind my bp medicine daily at 10AM"
    // Check for "remind me at" or "remind" + "at" pattern
    if (lowerText.contains('remind') && 
        (lowerText.contains('at') || lowerText.contains('daily') || 
         RegExp(r'\d+\s*(am|pm|:|\s)').hasMatch(lowerText))) {
      final scheduleCmd = _parseScheduleCommand(lowerText);
      if (scheduleCmd != null) {
        _lastScheduleCommand = scheduleCmd;
        return _ParseResult(VoiceCommand.schedule, scheduleCmd);
      }
    }

    // Confirm commands: "I took it", "yes", "took it", "I took", "done", "taken"
    if (lowerText.contains('took it') ||
        lowerText.contains('i took') ||
        lowerText == 'yes' ||
        lowerText.contains('yes i') ||
        lowerText == 'done' ||
        lowerText.contains('taken') ||
        lowerText.contains('confirm')) {
      return _ParseResult(VoiceCommand.confirm, null);
    }

    // Not yet commands: "not yet", "not now", "wait"
    if (lowerText.contains('not yet') ||
        lowerText.contains('not now') ||
        lowerText == 'wait' ||
        lowerText.contains('wait a')) {
      return _ParseResult(VoiceCommand.notYet, null);
    }

    // Snooze commands: "remind me later", "snooze", "later", "remind later"
    if (lowerText.contains('remind me later') ||
        lowerText.contains('remind later') ||
        lowerText == 'snooze' ||
        lowerText.contains('snooze') ||
        lowerText == 'later' ||
        (lowerText.contains('remind me') && !lowerText.contains('at'))) {
      return _ParseResult(VoiceCommand.snooze, null);
    }

    return _ParseResult(VoiceCommand.unknown, null);
  }

  ScheduleCommand? _parseScheduleCommand(String text) {
    // Extract medication name (e.g., "bp medicine", "blood pressure", "medicine")
    String medicationName = 'Blood Pressure Pill'; // default
    if (text.contains('bp') || text.contains('blood pressure')) {
      medicationName = 'Blood Pressure Pill';
    } else if (text.contains('medicine') || text.contains('medication')) {
      // Try to extract specific name
      final medMatch = RegExp(r'(my|the)\s+(\w+\s+)?(medicine|medication|pill)').firstMatch(text);
      if (medMatch != null && medMatch.group(2) != null) {
        medicationName = '${medMatch.group(2)!.trim()} ${medMatch.group(3)}';
      }
    }

    // Extract time - look for pattern after "at" (e.g., "remind me at 3:02 AM")
    // Find the part after "at" to extract time - handle various spacing
    String timeText = text;
    int atIndex = -1;
    
    // Try different "at" patterns: " at ", "at ", " at"
    atIndex = text.indexOf(' at ');
    if (atIndex != -1) {
      timeText = text.substring(atIndex + 4).trim();
    } else {
      atIndex = text.indexOf('at ');
      if (atIndex != -1) {
        timeText = text.substring(atIndex + 3).trim();
      } else {
        atIndex = text.indexOf(' at');
        if (atIndex != -1) {
          timeText = text.substring(atIndex + 3).trim();
        }
      }
    }
    
    // If no "at" found, try to find time pattern directly in the entire text
    if (atIndex == -1) {
      timeText = text;
    }
    
    int hour = 10; // default
    int minute = 0;
    bool isDaily = text.contains('daily') || text.contains('every day');

    // First try to parse word-based times like "ten thirty two PM", "three oh two PM"
    final wordTimeResult = _parseWordBasedTime(timeText);
    if (wordTimeResult == null) {
      // If word parsing fails, try the entire text
      final wordTimeResultFull = _parseWordBasedTime(text);
      if (wordTimeResultFull != null) {
        hour = wordTimeResultFull['hour']!;
        minute = wordTimeResultFull['minute']!;
        final period = wordTimeResultFull['period']!;
        
        // Convert to 24-hour format
        if (period == 'pm' && hour != 12) {
          hour += 12;
        } else if (period == 'am' && hour == 12) {
          hour = 0;
        }
      } else {
        // Match patterns like "10AM", "10 AM", "10:00 AM", "10:30 PM", "3:02 PM", "3 02 PM", "10:32 PM", "10:44 p.m."
        // Handle both "PM" and "p.m." formats (speech recognition may add periods)
        // First try with minutes (colon or one or more spaces between hour and minute)
        final timePatternWithMinutes = RegExp(r'(\d{1,2})(?::|\s+)(\d{2})\s*(a\.?m\.?|p\.?m\.?)', caseSensitive: false);
        var timeMatchWithMinutes = timePatternWithMinutes.firstMatch(timeText);
        
        // If not found in extracted timeText, try searching the entire text
        if (timeMatchWithMinutes == null) {
          timeMatchWithMinutes = timePatternWithMinutes.firstMatch(text);
        }
        
        // Also try a more flexible pattern that handles "10:32PM" (no space before PM)
        if (timeMatchWithMinutes == null) {
          final flexiblePattern = RegExp(r'(\d{1,2})(?::|\s+)(\d{2})(a\.?m\.?|p\.?m\.?)', caseSensitive: false);
          timeMatchWithMinutes = flexiblePattern.firstMatch(timeText);
          if (timeMatchWithMinutes == null) {
            timeMatchWithMinutes = flexiblePattern.firstMatch(text);
          }
        }
        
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
        } else {
          // Try to find just a number followed by am/pm (no minutes)
          // Handle both "PM" and "p.m." formats
          final simplePattern = RegExp(r'(\d{1,2})\s*(a\.?m\.?|p\.?m\.?)', caseSensitive: false);
          final simpleMatch = simplePattern.firstMatch(timeText);
          if (simpleMatch != null) {
            hour = int.parse(simpleMatch.group(1)!);
            // Normalize period: remove periods and convert to lowercase
            final period = simpleMatch.group(2)!.toLowerCase().replaceAll('.', '');
            if (period == 'pm' && hour != 12) {
              hour += 12;
            } else if (period == 'am' && hour == 12) {
              hour = 0;
            }
          } else {
            // If no match found, return null
            return null;
          }
        }
      }
    } else {
      hour = wordTimeResult['hour']!;
      minute = wordTimeResult['minute']!;
      final period = wordTimeResult['period']!;
      
      // Convert to 24-hour format
      if (period == 'pm' && hour != 12) {
        hour += 12;
      } else if (period == 'am' && hour == 12) {
        hour = 0;
      }
    }

    return ScheduleCommand(
      medicationName: medicationName,
      hour: hour,
      minute: minute,
      isDaily: isDaily,
    );
  }

  /// Parse word-based time like "ten thirty two PM", "three oh two PM", "two thirty PM"
  Map<String, dynamic>? _parseWordBasedTime(String text) {
    final lowerText = text.toLowerCase();
    
    // Number word mappings
    final numberWords = {
      'zero': 0, 'oh': 0, 'o': 0,
      'one': 1, 'two': 2, 'three': 3, 'four': 4, 'five': 5,
      'six': 6, 'seven': 7, 'eight': 8, 'nine': 9, 'ten': 10,
      'eleven': 11, 'twelve': 12, 'thirteen': 13, 'fourteen': 14, 'fifteen': 15,
      'sixteen': 16, 'seventeen': 17, 'eighteen': 18, 'nineteen': 19, 'twenty': 20,
      'thirty': 30, 'forty': 40, 'fifty': 50,
    };
    
    // Extract period (am/pm) - handle both "PM" and "p.m." formats
    String? period;
    // Check for " p.m." or " p m" or " pm" (with spaces)
    if (RegExp(r'\s+p\.?m\.?', caseSensitive: false).hasMatch(lowerText)) {
      period = 'pm';
    } else if (RegExp(r'\s+a\.?m\.?', caseSensitive: false).hasMatch(lowerText)) {
      period = 'am';
    } else if (RegExp(r'p\.?m\.?$', caseSensitive: false).hasMatch(lowerText)) {
      period = 'pm';
    } else if (RegExp(r'a\.?m\.?$', caseSensitive: false).hasMatch(lowerText)) {
      period = 'am';
    }
    
    if (period == null) return null;
    
    // Remove period and split into words
    final textWithoutPeriod = lowerText.replaceAll(RegExp(r'\s*(am|pm)\s*$'), '').trim();
    final words = textWithoutPeriod.split(RegExp(r'\s+'));
    
    if (words.isEmpty) return null;
    
    int hour = 0;
    int minute = 0;
    
    // Try to find hour (first number word, should be 1-12)
    for (int i = 0; i < words.length; i++) {
      final word = words[i];
      if (numberWords.containsKey(word)) {
        final num = numberWords[word]!;
        if (num >= 1 && num <= 12) {
          hour = num;
          // Check if next words are minutes
          if (i + 1 < words.length) {
            // Try to parse minutes
            minute = _parseMinuteWords(words.sublist(i + 1), numberWords);
          }
          break;
        }
      }
    }
    
    if (hour == 0) return null;
    
    return {
      'hour': hour,
      'minute': minute,
      'period': period,
    };
  }
  
  /// Parse minute words like "thirty two", "oh two", "fifteen"
  int _parseMinuteWords(List<String> words, Map<String, int> numberWords) {
    if (words.isEmpty) return 0;
    
    int minute = 0;
    
    // Handle "oh two", "oh five" etc. (like 02, 05)
    if (words.length >= 2 && 
        (words[0] == 'oh' || words[0] == 'o' || words[0] == 'zero') &&
        numberWords.containsKey(words[1])) {
      minute = numberWords[words[1]]!;
      return minute;
    }
    
    // Handle "thirty two", "fifteen", "twenty five", etc.
    // First pass: find tens (twenty, thirty, forty, fifty)
    int tens = 0;
    int units = 0;
    
    for (final word in words) {
      if (numberWords.containsKey(word)) {
        final num = numberWords[word]!;
        if (num >= 20 && num < 60) {
          // Tens (twenty, thirty, forty, fifty)
          tens = num;
        } else if (num >= 10 && num < 20) {
          // Teens (ten, eleven, twelve, thirteen, etc.) - these are complete numbers
          minute = num;
          return minute;
        } else if (num < 10) {
          // Units (one, two, etc.)
          units = num;
        }
      }
    }
    
    minute = tens + units;
    return minute;
  }

  void dispose() {
    _speech.cancel();
  }
}

class _ParseResult {
  _ParseResult(this.command, this.scheduleCommand);
  
  final VoiceCommand command;
  final ScheduleCommand? scheduleCommand;
}

