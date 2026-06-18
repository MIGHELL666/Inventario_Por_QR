import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'providers/inventory_provider.dart';
import 'theme/app_theme.dart';
import 'screens/dashboard_screen.dart';

/// MÉTODO MAIN: Punto de Entrada de la Aplicación
/// Es la primera función que se ejecuta al compilar e iniciar el programa en Dart.
void main() {
  // Asegura la inicialización de los servicios de enlace de Flutter (Binding).
  // Es estrictamente obligatorio agregarlo si se ejecutan llamadas de canales nativos o complementos
  // (como SharedPreferences o mobile_scanner) ANTES de invocar el método `runApp`.
  WidgetsFlutterBinding.ensureInitialized();

  // Inicia la ejecución de la UI inyectando los proveedores de estado en el árbol de widgets superior.
  runApp(
    // MultiProvider: Permite registrar múltiples controladores de estado en la raíz del proyecto.
    // Esto hace que cualquier widget hijo en cualquier pantalla pueda acceder a la instancia del
    // `InventoryProvider` de manera directa sin acoplamiento de constructores.
    MultiProvider(
      providers: [
        // ChangeNotifierProvider crea e instancia el proveedor de forma diferida en memoria.
        ChangeNotifierProvider(create: (_) => InventoryProvider())
      ],
      child: const MainApp(),
    ),
  );
}

/// CLASE: MainApp (StatelessWidget)
/// El widget raíz de toda la aplicación. No maneja estado interno mutable directo.
class MainApp extends StatelessWidget {
  const MainApp({super.key});

  @override
  Widget build(BuildContext context) {
    // MaterialApp es el contenedor de diseño estándar de Google.
    // Configura aspectos generales de navegación, internacionalización y el motor de renderizado de UI.
    return MaterialApp(
      title: 'Inventario QR',
      theme: AppTheme.lightTheme,               // Enlaza el tema global configurado en app_theme.dart
      debugShowCheckedModeBanner: false,        // Oculta la molesta cinta roja de "Debug" en la esquina superior derecha
      home: const DashboardScreen(),            // Define la pantalla inicial / de bienvenida (Dashboard)
    );
  }
}
