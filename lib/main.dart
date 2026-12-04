import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:web_socket_channel/web_socket_channel.dart';
import 'package:audioplayers/audioplayers.dart';

void main() {
  runApp(const StreamXClientApp());
}

class StreamXClientApp extends StatelessWidget {
  const StreamXClientApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'StreamX',
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark(useMaterial3: true),
      home: const ClientHomeScreen(),
    );
  }
}

class ClientHomeScreen extends StatefulWidget {
  const ClientHomeScreen({super.key});

  @override
  State<ClientHomeScreen> createState() => _ClientHomeScreenState();
}

class _ClientHomeScreenState extends State<ClientHomeScreen> {
  final TextEditingController _ipController = TextEditingController();
  WebSocketChannel? _channel;
  final AudioPlayer _audioPlayer = AudioPlayer();

  bool _isConnected = false;
  bool _isPlaying = false;
  String _statusMessage = 'সার্ভারের সাথে কানেক্ট করা হয়নি';

  @override
  void initState() {
    super.initState();
    // পিসি সার্ভারের স্ক্রিনে যে আইপি দেখা গিয়েছিল (যেমন: 10.168.147.93) তা এখানে দিতে পারেন
    _ipController.text = '10.168.147.93';
  }

  void _connectToServer() {
    final ip = _ipController.text.trim();
    if (ip.isEmpty) return;

    try {
      setState(() {
        _statusMessage = 'কানেক্ট হচ্ছে...';
      });

      final uri = Uri.parse('ws://$ip:8080');
      _channel = WebSocketChannel.connect(uri);

      setState(() {
        _isConnected = true;
        _statusMessage = 'কানেক্টেড! অডিও শোনার জন্য প্রস্তুত';
      });

      _channel!.stream.listen(
        (message) async {
          if (message is Uint8List) {
            await _audioPlayer.play(BytesSource(message));
            setState(() {
              _isPlaying = true;
            });
          }
        },
        onDone: () {
          _disconnectFromServer();
        },
        onError: (error) {
          setState(() {
            _statusMessage = 'এরর: $error';
            _isConnected = false;
          });
        },
      );
    } catch (e) {
      setState(() {
        _statusMessage = 'কানেকশন ফেইলড: $e';
        _isConnected = false;
      });
    }
  }

  void _disconnectFromServer() {
    _channel?.sink.close();
    _audioPlayer.stop();
    setState(() {
      _isConnected = false;
      _isPlaying = false;
      _statusMessage = 'ডিসকানেক্টেড';
    });
  }

  @override
  void dispose() {
    _channel?.sink.close();
    _audioPlayer.dispose();
    _ipController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('StreamX'), centerTitle: true),
      body: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  children: [
                    Text(
                      _statusMessage,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: _isConnected
                            ? Colors.greenAccent
                            : Colors.orangeAccent,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),
            TextField(
              controller: _ipController,
              enabled: !_isConnected,
              decoration: const InputDecoration(
                labelText: 'পিসির সার্ভার আইপি (Host IP)',
                hintText: 'যেমন: 10.168.147.93',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.computer),
              ),
              keyboardType: TextInputType.number,
            ),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: _isConnected
                    ? _disconnectFromServer
                    : _connectToServer,
                icon: Icon(_isConnected ? Icons.link_off : Icons.link),
                label: Text(
                  _isConnected ? 'ডিসকানেক্ট করুন' : 'সার্ভারে কানেক্ট করুন',
                  style: const TextStyle(fontSize: 16),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: _isConnected ? Colors.red : Colors.green,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
              ),
            ),
            const SizedBox(height: 16),
            if (_isPlaying)
              const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.volume_up, color: Colors.blueAccent),
                  SizedBox(width: 8),
                  Text(
                    'লাইভ অডিও রিসিভ ও প্লে হচ্ছে...',
                    style: TextStyle(color: Colors.blueAccent),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}
