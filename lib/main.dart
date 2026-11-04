import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'firebase_options.dart';
import 'repositories/auth_repository.dart';
import 'repositories/user_repository.dart';
import 'theme/app_fonts.dart';
import 'theme/app_theme.dart';
import 'viewmodels/auth_viewmodel.dart';
import 'views/auth/login_screen.dart';
import 'views/auth/verify_email_screen.dart';
import 'views/profile/profile_gate.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // The fonts ship inside the app (assets/fonts/), so text never needs the
  // network. Debug builds stop here if a font file is missing.
  GoogleFonts.config.allowRuntimeFetching = false;
  await verifyBundledFonts();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  runApp(
    MultiProvider(
      providers: [
        Provider<AuthRepository>(create: (_) => AuthRepository()),
        Provider<UserRepository>(create: (_) => UserRepository()),
        ChangeNotifierProvider<AuthViewModel>(
          create: (c) => AuthViewModel(c.read<AuthRepository>()),
        ),
      ],
      child: const JRunApp(),
    ),
  );
}

class JRunApp extends StatelessWidget {
  const JRunApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'JRun',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      // The layouts are tuned for normal text; a very large system font size
      // would clip numbers and chips, so it is capped at 1.15x.
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(
          textScaler: MediaQuery.textScalerOf(context)
              .clamp(maxScaleFactor: 1.15),
        ),
        child: child!,
      ),
      home: const AuthGate(),
    );
  }
}

/// Signed out -> login. Signed in but email not verified -> verify screen.
/// Signed in and verified -> profile gate / main shell.
class AuthGate extends StatefulWidget {
  const AuthGate({super.key});

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  // Keep one stream instance so rebuilding the gate does not resubscribe
  // (which would flash the loader and reset the screens below).
  late final Stream<User?> _authStream;

  @override
  void initState() {
    super.initState();
    _authStream = context.read<AuthViewModel>().authState;
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: _authStream,
      builder: (context, snap) {
        if (snap.connectionState == ConnectionState.waiting) {
          return const Scaffold(
              body: Center(child: CircularProgressIndicator()));
        }
        final user = snap.data;
        if (user == null) return const LoginScreen();

        final verified =
            FirebaseAuth.instance.currentUser?.emailVerified ?? user.emailVerified;
        if (!verified) {
          return VerifyEmailScreen(
            key: ValueKey('verify-${user.uid}'),
            email: user.email ?? '',
            onVerified: () => setState(() {}),
          );
        }
        return ProfileGate(key: ValueKey(user.uid), uid: user.uid);
      },
    );
  }
}
