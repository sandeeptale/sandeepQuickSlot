import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'repositories/firestore_repository.dart';
import 'cubits/venue_cubit.dart';
import 'cubits/slot_cubit.dart';
import 'cubits/booking_cubit.dart';
import 'screens/login_screen.dart';
import 'screens/venue_list_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp();

  // Set to true if you are running the Firebase Emulator Suite locally on your PC
  const bool useLocalEmulator = false;

  if (useLocalEmulator && kDebugMode) {
    try {
      FirebaseFirestore.instance.useFirestoreEmulator('127.0.0.1', 8080);
      await FirebaseAuth.instance.useAuthEmulator('127.0.0.1', 9099);
      print("Connected to local Firebase Emulators.");
    } catch (e) {
      print("Failed to connect to Firebase Emulators: $e");
    }
  }

  final firestoreRepository = FirestoreRepository();

  runApp(
    MultiRepositoryProvider(
      providers: [
        RepositoryProvider<FirestoreRepository>.value(value: firestoreRepository),
      ],
      child: MultiBlocProvider(
        providers: [
          BlocProvider<VenueCubit>(
            create: (context) => VenueCubit(firestoreRepository),
          ),
          BlocProvider<SlotCubit>(
            create: (context) => SlotCubit(firestoreRepository),
          ),
          BlocProvider<BookingCubit>(
            create: (context) => BookingCubit(firestoreRepository),
          ),
        ],
        child: const QuickSlotApp(),
      ),
    ),
  );
}

class QuickSlotApp extends StatelessWidget {
  const QuickSlotApp({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final currentUser = FirebaseAuth.instance.currentUser;

    return MaterialApp(
      title: 'QuickSlot',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.dark,
        primaryColor: const Color(0xFF00FF87),
        colorScheme: const ColorScheme.dark(
          primary: Color(0xFF00FF87),
          secondary: Color(0xFF00E5FF),
          background: Color(0xFF0F2027),
          surface: Color(0xFF203A43),
          error: Colors.redAccent,
        ),
        scaffoldBackgroundColor: const Color(0xFF0F2027),
        textTheme: const TextTheme(
          displayLarge: TextStyle(fontFamily: 'Outfit', fontWeight: FontWeight.bold),
          bodyLarge: TextStyle(fontFamily: 'Outfit'),
          bodyMedium: TextStyle(fontFamily: 'Outfit'),
        ),
        useMaterial3: true,
      ),
      home: currentUser != null ? const VenueListScreen() : const LoginScreen(),
    );
  }
}
