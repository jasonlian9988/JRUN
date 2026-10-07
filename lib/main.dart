import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'firebase_options.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  runApp(const MaterialApp(home: SmokeTest()));
}

class SmokeTest extends StatefulWidget {
  const SmokeTest({super.key});
  @override
  State<SmokeTest> createState() => _SmokeTestState();
}

class _SmokeTestState extends State<SmokeTest> {
  String result = 'not run';

  Future<void> run() async {
    try {
      final cred = await FirebaseAuth.instance.createUserWithEmailAndPassword(
        email: 'smoke${DateTime.now().millisecondsSinceEpoch}@test.com',
        password: 'Test1234!',
      );
      final uid = cred.user!.uid;
      await FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .set({'hello': 'jrun', 'at': FieldValue.serverTimestamp()});
      setState(() => result = 'OK: $uid');
    } catch (e) {
      setState(() => result = 'ERROR: $e');
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ElevatedButton(onPressed: run, child: const Text('Run test')),
          Padding(padding: const EdgeInsets.all(16), child: Text(result)),
        ],
      ),
    ),
  );
}