import 'package:flutter/material.dart';
import '../services/api_service.dart';

class ParseSmsScreen extends StatefulWidget {
  const ParseSmsScreen({super.key});

  @override
  State<ParseSmsScreen> createState() => _ParseSmsScreenState();
}

class _ParseSmsScreenState extends State<ParseSmsScreen> {
  final TextEditingController _smsController = TextEditingController();
  bool _isLoading = false;

  Future<void> _submitSms() async {
    final text = _smsController.text.trim();
    if (text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please paste an M-Pesa SMS first.')),
      );
      return;
    }

    setState(() => _isLoading = true);

    // Send to our backend
    final success = await ApiService.parseMpesaSms(text);

    // Prevent crashing if the user closed the screen while loading
    if (!mounted) return;

    setState(() => _isLoading = false);

    if (success) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('M-Pesa SMS automatically categorized and saved!'),
          backgroundColor: Colors.green,
        ),
      );
      Navigator.pop(context, true); // Go back to dashboard and trigger refresh
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Failed to parse SMS. Is Python running?'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  @override
  void dispose() {
    _smsController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[100],
      appBar: AppBar(
        title: const Text(
          'Auto-Parse M-Pesa',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: Colors.deepPurple,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Paste your Safaricom M-Pesa message below. We will extract the merchant, amount, and categorize it for you.',
                style: TextStyle(fontSize: 16, color: Colors.black87),
              ),
              const SizedBox(height: 20),
              TextField(
                controller: _smsController,
                maxLines: 7,
                decoration: InputDecoration(
                  hintText:
                      'e.g., OQ12AB34CD Confirmed. Ksh1,500.00 paid to NAIVAS SUPERMARKET...',
                  filled: true,
                  fillColor: Colors.white,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(15),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
              const SizedBox(height: 30),
              SizedBox(
                height: 55,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.deepPurple,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(15),
                    ),
                  ),
                  onPressed: _isLoading ? null : _submitSms,
                  child: _isLoading
                      ? const CircularProgressIndicator(color: Colors.white)
                      : const Text(
                          'Analyze & Save',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
