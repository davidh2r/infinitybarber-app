import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:url_launcher/url_launcher.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  // This widget is the root of your application.
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Infinity Barber (Flutter)',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFFD4AF37)),
      ),
      home: const AvailabilityPage(),
      debugShowCheckedModeBanner: false,
    );
  }
}

class AvailabilityPage extends StatefulWidget {
  const AvailabilityPage({super.key});
  @override
  State<AvailabilityPage> createState() => _AvailabilityPageState();
}

class _AvailabilityPageState extends State<AvailabilityPage> {
  final TextEditingController _dateCtrl = TextEditingController();
  final TextEditingController _barberCtrl = TextEditingController();
  final TextEditingController _serverCtrl = TextEditingController(
    text: 'http://192.168.0.100:5000',
  );
  List<String> _slots = [];
  bool _loading = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _dateCtrl.text =
        "${now.year.toString().padLeft(4, '0')}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}";
  }

  Future<void> _fetchAvailability() async {
    setState(() {
      _loading = true;
      _error = null;
      _slots = [];
    });
    final date = _dateCtrl.text.trim();
    final barber = _barberCtrl.text.trim();
    final base = _serverCtrl.text.trim().isEmpty
        ? 'http://127.0.0.1:5000'
        : _serverCtrl.text.trim();
    final uri = Uri.parse('$base/api/public/availability').replace(
      queryParameters: {
        'date': date,
        if (barber.isNotEmpty) 'barber_id': barber,
      },
    );
    try {
      final resp = await http.get(uri);
      if (resp.statusCode == 200) {
        final data = json.decode(resp.body) as Map<String, dynamic>;
        final slots = (data['slots'] as List<dynamic>)
            .map((e) => e.toString())
            .toList();
        setState(() {
          _slots = slots;
        });
      } else {
        setState(() {
          _error = 'Error ${resp.statusCode}';
        });
      }
    } catch (e) {
      setState(() {
        _error = e.toString();
      });
    } finally {
      setState(() {
        _loading = false;
      });
    }
  }

  Future<void> _openBookingWeb() async {
    final base = _serverCtrl.text.trim().isEmpty
        ? 'http://127.0.0.1:5000'
        : _serverCtrl.text.trim();
    final url = Uri.parse('$base/booking');
    if (!await launchUrl(url, mode: LaunchMode.externalApplication)) {
      setState(() {
        _error = 'No se pudo abrir la web.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final color = const Color(0xFFD4AF37);
    return Scaffold(
      appBar: AppBar(title: const Text('Infinity Barber – Disponibilidad')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              controller: _serverCtrl,
              decoration: const InputDecoration(
                labelText: 'Servidor (http://IP:5000)',
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _dateCtrl,
              decoration: const InputDecoration(
                labelText: 'Fecha (YYYY-MM-DD)',
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _barberCtrl,
              decoration: const InputDecoration(
                labelText: 'ID de Barbero (opcional)',
              ),
              keyboardType: TextInputType.number,
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                ElevatedButton(
                  onPressed: _loading ? null : _fetchAvailability,
                  child: const Text('Consultar'),
                ),
                const SizedBox(width: 12),
                OutlinedButton(
                  onPressed: _openBookingWeb,
                  child: const Text('Reservar en la Web'),
                ),
              ],
            ),
            const SizedBox(height: 16),
            if (_loading) const LinearProgressIndicator(),
            if (_error != null)
              Text(_error!, style: const TextStyle(color: Colors.red)),
            const SizedBox(height: 8),
            Expanded(
              child: _slots.isEmpty
                  ? const Center(child: Text('Sin datos'))
                  : GridView.count(
                      crossAxisCount: 3,
                      mainAxisSpacing: 8,
                      crossAxisSpacing: 8,
                      children: _slots.map((s) {
                        return Container(
                          padding: const EdgeInsets.symmetric(
                            vertical: 12,
                            horizontal: 8,
                          ),
                          decoration: BoxDecoration(
                            border: Border.all(color: color),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Center(
                            child: Text(
                              s,
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
