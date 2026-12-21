import 'package:flutter/material.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return const MaterialApp(
      debugShowCheckedModeBanner: false,
      home: RequestSongPage(),
    );
  }
}

class RequestSongPage extends StatefulWidget {
  const RequestSongPage({super.key});

  @override
  State<RequestSongPage> createState() => _RequestSongPageState();
}

class _RequestSongPageState extends State<RequestSongPage> {
  final _formKey = GlobalKey<FormState>();
  final _songTitleController = TextEditingController();
  final _dedicatedToController = TextEditingController();

  @override
  void dispose() {
    _songTitleController.dispose();
    _dedicatedToController.dispose();
    super.dispose();
  }

  void _sendRequest() {
    if (_formKey.currentState!.validate()) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => SongRequestPage(
            songTitle: _songTitleController.text.trim(),
            dedicatedTo: _dedicatedToController.text.trim(),
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Request a Song')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextFormField(
                controller: _songTitleController,
                decoration: const InputDecoration(
                  labelText: 'Song Title',
                  border: OutlineInputBorder(),
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Enter a song title';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _dedicatedToController,
                decoration: const InputDecoration(
                  labelText: 'Dedicated to',
                  border: OutlineInputBorder(),
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Enter who it is dedicated to';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 24),
              ElevatedButton(
                onPressed: _sendRequest,
                child: const Padding(
                  padding: EdgeInsets.symmetric(vertical: 14),
                  child: Text('Send Request'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class SongRequestPage extends StatelessWidget {
  final String songTitle;
  final String dedicatedTo;

  const SongRequestPage({
    super.key,
    required this.songTitle,
    required this.dedicatedTo,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Song Request')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Now Requested: \n$songTitle',
              style: const TextStyle(fontSize: 20),
            ),
            const SizedBox(height: 12),
            Text(
              'Dedicated to: $dedicatedTo',
              style: const TextStyle(fontSize: 20),
            ),
          ],
        ),
      ),
    );
  }
}