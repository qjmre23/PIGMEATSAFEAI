import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'providers/scan_provider.dart';
import 'screens/home_screen.dart';
import 'screens/supplier_list_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const MeatalyzerApp());
}

class MeatalyzerApp extends StatelessWidget {
  const MeatalyzerApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => ScanProvider()..loadAll(),
      child: MaterialApp(
        title: 'PigmeatSafeAI',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          colorScheme: ColorScheme.fromSeed(
            seedColor: const Color(0xFF2E7D32), // forest green
          ),
          useMaterial3: true,
        ),
        routes: {
          '/': (_) => const HomeScreen(),
          '/suppliers': (_) => const SupplierListScreen(),
        },
        initialRoute: '/',
      ),
    );
  }
}
