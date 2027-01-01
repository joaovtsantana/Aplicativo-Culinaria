import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class KitchenTimerPage extends StatefulWidget {
  const KitchenTimerPage({super.key});

  @override
  State<KitchenTimerPage> createState() => _KitchenTimerPageState();
}

class _KitchenTimerPageState extends State<KitchenTimerPage> {
  final _minutesController = TextEditingController(text: '5');
  final _secondsController = TextEditingController(text: '0');
  Timer? _timer;
  var _totalSeconds = 5 * 60;
  var _remainingSeconds = 5 * 60;
  var _isRunning = false;

  @override
  void dispose() {
    _timer?.cancel();
    _minutesController.dispose();
    _secondsController.dispose();
    super.dispose();
  }

  String get _formattedTime {
    final minutes = _remainingSeconds ~/ 60;
    final seconds = _remainingSeconds % 60;
    return '${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
  }

  void _setDuration(int minutes, [int seconds = 0]) {
    _timer?.cancel();
    final total = minutes * 60 + seconds;
    setState(() {
      _minutesController.text = '$minutes';
      _secondsController.text = '$seconds';
      _totalSeconds = total;
      _remainingSeconds = total;
      _isRunning = false;
    });
  }

  void _applyCustomDuration() {
    final minutes = int.tryParse(_minutesController.text) ?? 0;
    final seconds = int.tryParse(_secondsController.text) ?? 0;
    if (minutes < 0 ||
        seconds < 0 ||
        seconds > 59 ||
        (minutes == 0 && seconds == 0)) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Enter a valid duration.')));
      return;
    }
    _setDuration(minutes, seconds);
  }

  void _toggleTimer() {
    if (_isRunning) {
      _timer?.cancel();
      setState(() => _isRunning = false);
      return;
    }
    if (_remainingSeconds == 0) _remainingSeconds = _totalSeconds;
    if (_remainingSeconds == 0) return;
    setState(() => _isRunning = true);
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      if (_remainingSeconds <= 1) {
        _timer?.cancel();
        setState(() {
          _remainingSeconds = 0;
          _isRunning = false;
        });
        SystemSound.play(SystemSoundType.alert);
        _showFinishedDialog();
      } else {
        setState(() => _remainingSeconds--);
      }
    });
  }

  void _reset() {
    _timer?.cancel();
    setState(() {
      _remainingSeconds = _totalSeconds;
      _isRunning = false;
    });
  }

  Future<void> _showFinishedDialog() async {
    if (!mounted) return;
    await showDialog<void>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Timer finished'),
        content: const Text('Your kitchen timer has finished.'),
        actions: [
          FilledButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final progress = _totalSeconds == 0
        ? 0.0
        : _remainingSeconds / _totalSeconds;
    return Scaffold(
      appBar: AppBar(title: const Text('Kitchen timer')),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                children: [
                  SizedBox(
                    width: 220,
                    height: 220,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        CircularProgressIndicator(
                          value: progress,
                          strokeWidth: 12,
                          color: Theme.of(context).colorScheme.primary,
                          backgroundColor: Theme.of(context)
                              .colorScheme
                              .surfaceContainerHighest,
                        ),
                        Text(
                          _formattedTime,
                          style: Theme.of(context).textTheme.displaySmall,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      FilledButton.icon(
                        onPressed: _toggleTimer,
                        icon: Icon(_isRunning ? Icons.pause : Icons.play_arrow),
                        label: Text(_isRunning ? 'Pause' : 'Start'),
                      ),
                      const SizedBox(width: 12),
                      OutlinedButton.icon(
                        onPressed: _reset,
                        icon: const Icon(Icons.restart_alt),
                        label: const Text('Reset'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),
          Text('Quick presets', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final minutes in [1, 5, 10, 15, 30])
                OutlinedButton(
                  onPressed: () => _setDuration(minutes),
                  child: Text('$minutes min'),
                ),
            ],
          ),
          const SizedBox(height: 20),
          Text(
            'Custom duration',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _minutesController,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Minutes'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextField(
                  controller: _secondsController,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Seconds'),
                ),
              ),
              const SizedBox(width: 12),
              IconButton.filled(
                tooltip: 'Set duration',
                onPressed: _isRunning ? null : _applyCustomDuration,
                icon: const Icon(Icons.check),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
