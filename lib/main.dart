import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'screens/home_screen.dart';
import 'services/beaches_storage.dart'; // Importamos tu nueva memoria

void main() async {
  // Aseguramos que Flutter está listo
  WidgetsFlutterBinding.ensureInitialized();

  // MAGIA: Cargamos tus playas personalizadas antes de arrancar
  await BeachesStorage.inicializar();

  SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'App Mareas',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.dark,
        primaryColor: Colors.cyanAccent,
      ),
      home: const HomeScreen(),
    );
  }
}
