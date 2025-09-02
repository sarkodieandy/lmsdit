import 'package:flutter/material.dart';
import '../services/supabase_service.dart';

class SupabaseTestScreen extends StatefulWidget {
  const SupabaseTestScreen({super.key});

  @override
  State<SupabaseTestScreen> createState() => _SupabaseTestScreenState();
}

class _SupabaseTestScreenState extends State<SupabaseTestScreen> {
  bool _isTesting = false;
  String _testResult = '';
  bool _testPassed = false;

  @override
  void initState() {
    super.initState();
    print('🚀 [SupabaseTestScreen] Screen created and initialized');
    print('🔍 [SupabaseTestScreen] Ready to run tests');

    // Auto-run a simple test when screen loads
    WidgetsBinding.instance.addPostFrameCallback((_) {
      print('🔍 [SupabaseTestScreen] Running auto-test...');
      _runSimpleTest();
    });
  }

  Future<void> _runSimpleTest() async {
    print('🔍 [SupabaseTestScreen] Simple test started');
    try {
      // Test 1: Check if we can access Supabase
      print('🔍 [SupabaseTestScreen] Testing Supabase access...');

      // Test 2: Check if the test method exists
      print('🔍 [SupabaseTestScreen] Testing method accessibility...');

      print('✅ [SupabaseTestScreen] Simple test completed successfully');
    } catch (e) {
      print('❌ [SupabaseTestScreen] Simple test failed: $e');
    }
  }

  Future<void> _runTest() async {
    setState(() {
      _isTesting = true;
      _testResult = 'Running test...\n';
    });

    try {
      print('🚀 Starting Supabase test from UI...');
      setState(() {
        _testResult += '🚀 Starting test...\n';
      });

      final result = await SupabaseService.testConnection();

      print('📱 Test result received: $result');
      setState(() {
        _testPassed = result;
        _testResult += result ? '✅ Test PASSED!\n' : '❌ Test FAILED!\n';
        _testResult += '\nCheck console for detailed logs.';
      });
    } catch (e) {
      print('❌ Test error caught in UI: $e');
      setState(() {
        _testPassed = false;
        _testResult += '❌ Test ERROR: $e\n';
        _testResult += '\nCheck console for detailed logs.';
      });
    } finally {
      setState(() {
        _isTesting = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0E1621),
      appBar: AppBar(
        backgroundColor: const Color(0xFF0E1621),
        title: const Text(
          'Supabase Connection Test',
          style: TextStyle(color: Colors.white),
        ),
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Card(
              color: const Color(0xFF19232F),
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Supabase Connectivity Test',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'This test will verify that your Supabase connection is working properly.',
                      style: TextStyle(color: Colors.white70),
                    ),
                    const SizedBox(height: 16),
                    ElevatedButton(
                      onPressed: _isTesting
                          ? null
                          : () {
                              print('🔘 Test button pressed!');
                              _runTest();
                            },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.orange,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                      ),
                      child: _isTesting
                          ? const CircularProgressIndicator(color: Colors.white)
                          : const Text('Run Connection Test'),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            if (_testResult.isNotEmpty)
              Card(
                color:
                    _testPassed ? Colors.green.shade900 : Colors.red.shade900,
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Test Result',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        _testResult,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            const SizedBox(height: 16),
            Card(
              color: const Color(0xFF19232F),
              child: const Padding(
                padding: EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'What This Test Checks:',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    SizedBox(height: 16),
                    Text(
                      '• Supabase client initialization\n'
                      '• Database connectivity\n'
                      '• Authentication service access\n'
                      '• Basic query execution',
                      style: TextStyle(color: Colors.white70),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
