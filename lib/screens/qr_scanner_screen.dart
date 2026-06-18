import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:provider/provider.dart';
import '../providers/inventory_provider.dart';
import 'product_form_screen.dart';

/// CLASE: QrScannerScreen (StatefulWidget)
/// Permite capturar códigos de barras o códigos QR haciendo uso del paquete `mobile_scanner`.
/// Tiene una bandera opcional `returnCodeOnly`:
/// - Si es true: Solo actúa como selector de código y retorna la clave de vuelta.
/// - Si es false: Al detectar un código, ejecuta automáticamente el flujo de inventario (detalles o incremento).
class QrScannerScreen extends StatefulWidget {
  final bool returnCodeOnly; 

  const QrScannerScreen({
    super.key,
    this.returnCodeOnly = false,
  });

  @override
  State<QrScannerScreen> createState() => _QrScannerScreenState();
}

class _QrScannerScreenState extends State<QrScannerScreen> {
  // --- CONTROLADOR DE CÁMARA ---
  // MobileScannerController administra la cámara física, la velocidad de detección y la cámara activa (trasera/frontal).
  final MobileScannerController _scannerController = MobileScannerController(
    detectionSpeed: DetectionSpeed.normal,
    facing: CameraFacing.back, // Cámara trasera por defecto
  );
  
  // --- VARIABLES DE ESTADO LOCAL ---
  bool _hasScanned = false; // Bandera de bloqueo para evitar múltiples lecturas encadenadas por milisegundos
  bool _showFallback = false; // Indica si se debe mostrar el simulador manual (por ejemplo, en emuladores o web)

  // --- LIFECYCLE: dispose ---
  // Detiene y libera la cámara del dispositivo para evitar que la cámara quede encendida consumiendo recursos.
  @override
  void dispose() {
    _scannerController.dispose();
    super.dispose();
  }

  // --- CONTROL DE CÓDIGOS ---

  /// _onCodeDetected:
  /// Se gatilla cuando la cámara decodifica con éxito un código QR/Barras.
  void _onCodeDetected(String code) {
    if (_hasScanned) return; // Si ya se está procesando un escaneo previo, abortamos
    setState(() {
      _hasScanned = true;
    });

    _scannerController.stop(); // Apagamos la cámara temporalmente

    // Si solo queríamos obtener el texto del código, regresamos a la pantalla anterior enviándolo
    if (widget.returnCodeOnly) {
      Navigator.of(context).pop(code);
      return;
    }

    final inventory = Provider.of<InventoryProvider>(context, listen: false);
    final product = inventory.getProductById(code); // Consultamos al provider si el código ya existe

    if (product != null) {
      // CASO A: El producto ya está registrado en la base de datos.
      // Se despliega un panel flotante inferior (BottomSheet) con el resumen y acciones rápidas.
      showModalBottomSheet(
        context: context,
        isDismissible: false, // Evita cerrar el modal tocando fuera
        enableDrag: false,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        builder: (context) {
          return SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(24.0),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: Colors.green[50],
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(Icons.check_circle, color: Colors.green, size: 28),
                      ),
                      const SizedBox(width: 12),
                      const Expanded(
                        child: Text(
                          'Producto Encontrado',
                          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Text(
                    product.name,
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Código: ${product.id} | Categoría: ${product.category}',
                    style: TextStyle(color: Colors.grey[600], fontSize: 13),
                  ),
                  Text(
                    'Stock Actual: ${product.quantity} unidades',
                    style: TextStyle(
                      color: product.isLowStock ? Colors.red[700] : Colors.green[700],
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 24),
                  Row(
                    children: [
                      // ACCIÓN 1: Ir a editar el formulario completo del producto
                      Expanded(
                        child: OutlinedButton(
                          style: OutlinedButton.styleFrom(
                            side: const BorderSide(color: Colors.indigo),
                            foregroundColor: Colors.indigo,
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          onPressed: () {
                            Navigator.of(context).pop(); // Cierra el BottomSheet
                            Navigator.of(context).pushReplacement(
                              MaterialPageRoute(
                                builder: (_) => ProductFormScreen(product: product),
                              ),
                            );
                          },
                          child: const Text('Editar Producto'),
                        ),
                      ),
                      const SizedBox(width: 12),
                      // ACCIÓN 2: Incrementar el stock en +1 de forma inmediata
                      Expanded(
                        child: ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.indigo,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          onPressed: () async {
                            final updatedProduct = product.copyWith(
                              quantity: product.quantity + 1,
                            );
                            await inventory.updateProduct(updatedProduct);
                            if (context.mounted) {
                              Navigator.of(context).pop(); // Cierra el BottomSheet
                              Navigator.of(context).pop(); // Vuelve al Dashboard
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text('Se añadió 1 unidad a "${product.name}" (Nuevo total: ${updatedProduct.quantity})'),
                                  behavior: SnackBarBehavior.floating,
                                ),
                              );
                            }
                          },
                          child: const Text('+1 Rápido'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  // ACCIÓN 3: Volver a encender la cámara y omitir la lectura
                  TextButton(
                    onPressed: () {
                      Navigator.of(context).pop(); // Cierra el BottomSheet
                      setState(() {
                        _hasScanned = false; // Desbloquea
                      });
                      _scannerController.start(); // Reinicia la cámara
                    },
                    child: const Center(
                      child: Text('Escanear Otro Producto', style: TextStyle(color: Colors.grey)),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      );
    } else {
      // CASO B: El producto no existe en el inventario.
      // Redireccionamos directamente a la creación del producto con el código ya pre-llenado.
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => ProductFormScreen(initialCode: code),
        ),
      );
    }
  }

  /// _submitSimulatedCode:
  /// Simula la lectura manual de un QR cuando no hay hardware de cámara disponible.
  void _submitSimulatedCode(String code) {
    if (code.trim().isEmpty) return;
    _onCodeDetected(code.trim());
  }

  // --- MÉTODO BUILD ---
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Escanear Código QR'),
        actions: [
          // BOTÓN APPBAR: Alternar entre la cámara activa y el simulador de teclado
          IconButton(
            icon: Icon(_showFallback ? Icons.camera : Icons.keyboard),
            tooltip: _showFallback ? 'Usar Cámara' : 'Simular Código',
            onPressed: () {
              setState(() {
                _showFallback = !_showFallback;
                if (!_showFallback) {
                  _hasScanned = false;
                  _scannerController.start();
                } else {
                  _scannerController.stop(); // Apaga la cámara si se pasa al modo manual
                }
              });
            },
          ),
          // BOTÓN APPBAR: Control del Flash (Linterna de la cámara)
          if (!_showFallback)
            ValueListenableBuilder(
              valueListenable: _scannerController, // Escucha el estado nativo del controlador de la cámara
              builder: (context, state, child) {
                if (!state.isInitialized) return const SizedBox.shrink();
                return IconButton(
                  icon: Icon(
                    state.torchState == TorchState.on ? Icons.flash_on : Icons.flash_off,
                  ),
                  onPressed: () => _scannerController.toggleTorch(),
                );
              },
            ),
        ],
      ),
      body: _showFallback
          ? _buildManualSimulatedScanner() // Muestra la interfaz alternativa de teclado
          : Stack(
              children: [
                // CAPA 1: Captura de Cámara en vivo
                MobileScanner(
                  controller: _scannerController,
                  onDetect: (capture) {
                    final List<Barcode> barcodes = capture.barcodes;
                    if (barcodes.isNotEmpty && barcodes.first.rawValue != null) {
                      _onCodeDetected(barcodes.first.rawValue!); // Procesa el código encontrado
                    }
                  },
                  errorBuilder: (context, error, child) {
                    // FALLBACK AUTOMÁTICO:
                    // Si ocurre un error de inicialización (ej. permisos denegados o falta de cámara en el emulador),
                    // se re-dirige al usuario al simulador manual de forma limpia sin colapsar la app.
                    WidgetsBinding.instance.addPostFrameCallback((_) {
                      if (!_showFallback) {
                        setState(() {
                          _showFallback = true;
                        });
                      }
                    });
                    return const Center(child: CircularProgressIndicator());
                  },
                ),

                // CAPA 2: Retícula de Mira Láser y Texto Informativo
                Positioned.fill(
                  child: Container(
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.4),
                    ),
                    child: Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Container(
                            width: 250,
                            height: 250,
                            decoration: BoxDecoration(
                              border: Border.all(color: Colors.indigo, width: 3),
                              borderRadius: BorderRadius.circular(24),
                            ),
                            child: Stack(
                              children: [
                                Align(
                                  alignment: Alignment.center,
                                  child: Container(
                                    height: 2,
                                    color: Colors.red, // Línea roja láser decorativa
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 24),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                            decoration: BoxDecoration(
                              color: Colors.black.withValues(alpha: 0.7),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: const Text(
                              'Encuadra el código QR aquí',
                              style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
    );
  }

  // --- SUB-WIDGET: Simulador Manual ---
  // Ideal para examenes de desarrollo y depuración web/emuladores.
  Widget _buildManualSimulatedScanner() {
    final TextEditingController mockController = TextEditingController();
    return Padding(
      padding: const EdgeInsets.all(24.0),
      child: Center(
        child: SingleChildScrollView(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.qr_code_2,
                size: 96,
                color: Colors.indigo.withValues(alpha: 0.8),
              ),
              const SizedBox(height: 16),
              const Text(
                'Simulador de Escáner',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              Text(
                'Útil para pruebas en simuladores, navegadores web o si los permisos de la cámara no están disponibles.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.grey[600], fontSize: 14),
              ),
              const SizedBox(height: 24),
              TextField(
                controller: mockController,
                decoration: InputDecoration(
                  labelText: 'Ingresa un Código QR ficticio',
                  hintText: 'Ej. QR-123456',
                  suffixIcon: IconButton(
                    icon: const Icon(Icons.arrow_forward),
                    onPressed: () => _submitSimulatedCode(mockController.text),
                  ),
                ),
                onSubmitted: (val) => _submitSimulatedCode(val),
              ),
              const SizedBox(height: 16),
              const Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'Códigos rápidos de prueba:',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                ),
              ),
              const SizedBox(height: 8),
              // Chips de prueba rápida para hacer clicks e ingresar datos sin teclear
              Wrap(
                spacing: 8,
                children: [
                  ActionChip(
                    label: const Text('PROD-001'),
                    onPressed: () => _submitSimulatedCode('PROD-001'),
                  ),
                  ActionChip(
                    label: const Text('PROD-002'),
                    onPressed: () => _submitSimulatedCode('PROD-002'),
                  ),
                  ActionChip(
                    label: const Text('NUEVO-QR'),
                    onPressed: () => _submitSimulatedCode('NUEVO-QR'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
