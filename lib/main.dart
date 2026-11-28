import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:speech_to_text/speech_to_text.dart';

import 'intent.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(DemoApp(store: DemandStore(SharedPreferencesAsync())));
}

class DemandStore {
  DemandStore(this.preferences);
  final SharedPreferencesAsync preferences;
  static const key = 'competition_demands_v1';

  Future<List<Map<String, dynamic>>> load() async {
    final raw = await preferences.getString(key);
    if (raw == null) return [];
    return (jsonDecode(raw) as List).cast<Map<String, dynamic>>();
  }

  Future<void> add(Map<String, dynamic> need) async {
    await preferences.setString(key, jsonEncode([need, ...await load()]));
  }
}

class DemoApp extends StatelessWidget {
  const DemoApp({super.key, required this.store});
  final DemandStore store;

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: '99 WORKS',
    theme: ThemeData(colorSchemeSeed: const Color(0xff174d3b)),
    home: Scaffold(
      appBar: AppBar(title: const Text('99 WORKS')),
      body: Builder(
        builder: (context) => page([
          Image.asset('assets/logo.png', width: 120, height: 120),
          Text(
            'Every Skill Has Value',
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          const Text('Voice-first competition prototype'),
          const Text(
            'Speak a requirement in Telugu, review it and publish it to the local demo board.',
          ),
          FilledButton.icon(
            icon: const Icon(Icons.mic),
            label: const Text('Save My Need'),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => SaveNeed(store: store)),
            ),
          ),
          OutlinedButton.icon(
            icon: const Icon(Icons.list_alt),
            label: const Text('Demand Services'),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => DemandPage(store: store)),
            ),
          ),
        ]),
      ),
    ),
  );
}

Widget page(List<Widget> children) => Center(
  child: ConstrainedBox(
    constraints: const BoxConstraints(maxWidth: 620),
    child: ListView(
      padding: const EdgeInsets.all(24),
      children: [
        for (final child in children)
          Padding(padding: const EdgeInsets.only(bottom: 15), child: child),
      ],
    ),
  ),
);

String dateLabel(DateTime date) => '${date.day}/${date.month}/${date.year}';

class SaveNeed extends StatefulWidget {
  const SaveNeed({super.key, required this.store});
  final DemandStore store;
  @override
  State<SaveNeed> createState() => _SaveNeedState();
}

class _SaveNeedState extends State<SaveNeed> {
  final _speech = SpeechToText();
  final _tts = FlutterTts();
  final _requirement = TextEditingController();
  final _workers = TextEditingController();
  String? _originalSpeech;
  String? _category;
  String _village = 'Demo Village A';
  DateTime? _date;
  bool _starting = false;
  bool _saving = false;
  bool _saved = false;
  bool _receivedSpeech = false;
  String _message = '';

  @override
  void dispose() {
    _speech.cancel();
    _requirement.dispose();
    _workers.dispose();
    super.dispose();
  }

  void _extract(String input) {
    final intent = extractIntent(input, DateTime.now());
    setState(() {
      _category = intent.category;
      _workers.text = intent.workers?.toString() ?? '';
      _date = intent.date;
      _message = intent.category == null
          ? 'Review the details. If no category is selected, this will be saved under Other.'
          : 'Review the extracted details before saving.';
    });
  }

  Future<void> _listen() async {
    if (_speech.isListening) {
      await _speech.stop();
      return;
    }
    if (_starting || _saving) return;
    setState(() {
      _starting = true;
      _receivedSpeech = false;
      _message = 'Starting Telugu microphone…';
    });
    try {
      final available = await _speech.initialize(
        onStatus: (status) {
          if (!mounted) return;
          setState(() {
            if (status == SpeechToText.doneStatus && !_receivedSpeech) {
              _message = 'No clear speech was recognized. Try again or type the requirement.';
            }
          });
        },
        onError: (error) {
          if (!mounted) return;
          setState(
            () => _message = switch (error.errorMsg) {
              'error_permission' || 'error_not_allowed' => 'Microphone permission denied. Allow access or use manual entry.',
              'error_no_match' || 'error_speech_timeout' => 'No clear speech was recognized. Try again or type the requirement.',
              _ => 'Telugu recognition could not complete. Try again or use manual entry.',
            },
          );
        },
      );
      if (!mounted) return;
      if (!available) {
        setState(
          () => _message = 'Microphone permission or browser speech recognition is unavailable. Use manual entry.',
        );
        return;
      }
      // Browser recognition supports a requested language but does not expose a locale inventory.
      String locale = 'te-IN';
      if (!kIsWeb) {
        final locales = await _speech.locales();
        if (!mounted) return;
        final supported = locales
            .where(
              (item) =>
                  item.localeId.replaceAll('_', '-').toLowerCase() == 'te-in',
            )
            .firstOrNull;
        if (supported == null) {
          setState(
            () => _message = 'This speech engine does not list Telugu (India). Use manual entry.',
          );
          return;
        }
        locale = supported.localeId;
      }
      await _speech.listen(
        listenOptions: SpeechListenOptions(
          localeId: locale,
          partialResults: true,
          listenMode: ListenMode.dictation,
        ),
        onResult: (result) {
          if (!mounted || result.recognizedWords.trim().isEmpty) return;
          _receivedSpeech = true;
          _requirement.text = result.recognizedWords;
          setState(() => _originalSpeech = result.recognizedWords);
          if (result.finalResult) _extract(result.recognizedWords);
        },
      );
    } catch (_) {
      if (mounted) {
        setState(
          () => _message = 'Could not start Telugu speech recognition. Check microphone access or type your request.',
        );
      }
    } finally {
      if (mounted) setState(() => _starting = false);
    }
  }

  Future<void> _save() async {
    if (_saving || _saved || _starting || _speech.isListening) return;
    final count = int.tryParse(_workers.text.trim());
    final text = _requirement.text.trim();
    final date = _date;
    if (count == null ||
        count < 1 ||
        count > 999 ||
        text.isEmpty ||
        date == null) {
      setState(() => _message = 'Enter a requirement, date and 1–999 workers.');
      return;
    }
    setState(() => _saving = true);
    try {
      await widget.store.add({
        'requirement': text,
        'originalSpeech': _originalSpeech,
        'category': _category ?? detectServiceCategory(text) ?? otherCategory,
        'workers': count,
        'date': date.toIso8601String(),
        'village': _village,
        'status': 'Open',
      });
    } catch (_) {
      if (mounted) {
        setState(() {
          _saving = false;
          _message = 'Could not save to this device. Try again.';
        });
      }
      return;
    }
    if (!mounted) return;
    setState(() {
      _saving = false;
      _saved = true;
      _message = 'Requirement saved.';
    });
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(builder: (_) => DemandPage(store: widget.store)),
    );
    try {
      if (await _tts.isLanguageAvailable('te-IN') == true) {
        await _tts.setLanguage('te-IN');
        await _tts.speak('మీ పని అవసరం సేవ్ అయింది.');
      }
    } catch (_) {
      // Text confirmation remains available when Telugu speech output is unavailable.
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Save My Need')),
    body: page([
      const Text('Speak in Telugu or type your requirement below.'),
      FilledButton.icon(
        onPressed: _starting || _saving ? null : _listen,
        icon: Icon(_speech.isListening ? Icons.stop : Icons.mic),
        label: Text(_speech.isListening ? 'Stop listening' : 'Speak in Telugu'),
      ),
      TextField(
        controller: _requirement,
        maxLines: 3,
        maxLength: 500,
        enabled: !_speech.isListening && !_saving,
        decoration: const InputDecoration(
          labelText: 'Requirement (voice or manual input)',
        ),
      ),
      if (_originalSpeech case final String spoken)
        Text('Original voice transcript: $spoken'),
      OutlinedButton(
        onPressed: _starting || _saving || _speech.isListening
            ? null
            : () => _extract(_requirement.text),
        child: const Text('Extract details from text'),
      ),
      DropdownButtonFormField<String>(
        initialValue: _category,
        items: [
          for (final category in serviceCategories)
            DropdownMenuItem(value: category, child: Text(category)),
        ],
        // Recreate the form field when intent extraction changes the category.
        key: ValueKey(_category),
        decoration: const InputDecoration(
          labelText: 'Service category (optional)',
        ),
        onChanged: _saving
            ? null
            : (value) => setState(() => _category = value),
      ),
      TextField(
        controller: _workers,
        keyboardType: TextInputType.number,
        decoration: const InputDecoration(labelText: 'Required workers'),
      ),
      OutlinedButton(
        onPressed: _saving
            ? null
            : () async {
                final now = DateUtils.dateOnly(DateTime.now());
                final date = await showDatePicker(
                  context: context,
                  initialDate: _date ?? now,
                  firstDate: now,
                  lastDate: now.add(const Duration(days: 365)),
                );
                if (mounted && date != null) setState(() => _date = date);
              },
        child: Text(
          _date == null
              ? 'Choose required date'
              : 'Required date: ${dateLabel(_date!)}',
        ),
      ),
      DropdownButtonFormField<String>(
        initialValue: _village,
        items: [
          for (final village in const ['Demo Village A', 'Demo Village B'])
            DropdownMenuItem(value: village, child: Text(village)),
        ],
        decoration: const InputDecoration(labelText: 'Demo location'),
        onChanged: _saving
            ? null
            : (value) => setState(() => _village = value!),
      ),
      if (_message.isNotEmpty)
        Semantics(liveRegion: true, child: Text(_message)),
      FilledButton(
        onPressed: _saving || _saved || _starting || _speech.isListening
            ? null
            : _save,
        child: Text(_saving ? 'Saving…' : 'Confirm and save'),
      ),
    ]),
  );
}

class DemandPage extends StatefulWidget {
  const DemandPage({super.key, required this.store});
  final DemandStore store;
  @override
  State<DemandPage> createState() => _DemandPageState();
}

class _DemandPageState extends State<DemandPage> {
  late Future<List<Map<String, dynamic>>> _records = widget.store.load();

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Demand Services')),
    body: FutureBuilder<List<Map<String, dynamic>>>(
      future: _records,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return page([
            const Text('Could not load local requirements.'),
            OutlinedButton(
              onPressed: () => setState(() => _records = widget.store.load()),
              child: const Text('Retry'),
            ),
          ]);
        }
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final records = snapshot.data!;
        return page([
          if (records.isEmpty)
            const Text('No saved requirements on this device.'),
          for (final need in records)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      need['category'] as String,
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    Text(need['requirement'] as String),
                    if (need['originalSpeech'] != null &&
                        need['originalSpeech'] != need['requirement'])
                      Text(
                        'Original voice transcript: ${need['originalSpeech']}',
                      ),
                    Text(
                      'Required date: ${dateLabel(DateTime.parse(need['date'] as String))}',
                    ),
                    Text('Workers: ${need['workers']}'),
                    Text('Location: ${need['village']}'),
                    Text('Status: ${need['status']}'),
                  ],
                ),
              ),
            ),
        ]);
      },
    ),
  );
}
