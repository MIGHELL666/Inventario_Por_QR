import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/product.dart';
import '../providers/inventory_provider.dart';
import 'qr_scanner_screen.dart';

/// CLASE: ProductFormScreen
/// Es un StatefulWidget debido a que maneja un estado interno temporal y local:
/// controladores de texto, valores de contadores e inicialización de campos en el formulario.
class ProductFormScreen extends StatefulWidget {
  final Product? product; // Si recibe un producto, la pantalla entra en modo "Edición"; si es nulo, es "Creación".
  final String? initialCode; // Código pre-llenado en caso de venir de un escaneo QR exitoso.

  const ProductFormScreen({
    super.key,
    this.product,
    this.initialCode,
  });

  @override
  State<ProductFormScreen> createState() => _ProductFormScreenState();
}

class _ProductFormScreenState extends State<ProductFormScreen> {
  // --- CONTROL DE FORMULARIO ---
  // GlobalKey se usa para identificar de forma única este formulario y validar su estado desde el código.
  final _formKey = GlobalKey<FormState>();
  
  // --- CONTROLADORES DE TEXTO ---
  // TextEditingController permite leer, escribir y modificar los textos de los campos de entrada de forma programática.
  late TextEditingController _idController;
  late TextEditingController _nameController;
  late TextEditingController _categoryController;
  late TextEditingController _priceController;
  
  // --- VARIABLES DE ESTADO LOCAL ---
  int _quantity = 1;              // Cantidad actual del producto (por defecto 1)
  int _minStock = 5;              // Cantidad mínima de stock para alerta (por defecto 5)
  late DateTime _registrationDate; // Fecha de registro del producto
  bool _isEditing = false;        // Bandera que determina si estamos en modo edición o creación

  // --- LIFECYCLE: initState ---
  // Se ejecuta una única vez cuando el widget de la pantalla es insertado en el árbol de widgets.
  // Aquí inicializamos los controladores de texto según estemos editando o creando un producto.
  @override
  void initState() {
    super.initState();
    _isEditing = widget.product != null; // Si se pasó un producto, activamos el modo edición
    
    // Inicialización de textos por defecto u obtenidos del producto existente
    _idController = TextEditingController(
      text: _isEditing ? widget.product!.id : (widget.initialCode ?? ''),
    );
    _nameController = TextEditingController(
      text: _isEditing ? widget.product!.name : '',
    );
    _categoryController = TextEditingController(
      text: _isEditing ? widget.product!.category : '',
    );
    _priceController = TextEditingController(
      text: _isEditing ? widget.product!.price.toStringAsFixed(2) : '',
    );
    
    // Inicialización de contadores de stock y fecha
    _quantity = _isEditing ? widget.product!.quantity : 1;
    _minStock = _isEditing ? widget.product!.minStock : 5;
    _registrationDate = _isEditing ? widget.product!.registrationDate : DateTime.now();
  }

  // --- LIFECYCLE: dispose ---
  // Se ejecuta automáticamente cuando el widget se destruye permanentemente (al cerrar la pantalla).
  // Es crítico hacer `dispose()` de los controladores de texto para liberar memoria y prevenir fugas de recursos (memory leaks).
  @override
  void dispose() {
    _idController.dispose();
    _nameController.dispose();
    _categoryController.dispose();
    _priceController.dispose();
    super.dispose();
  }

  // --- MÉTODOS DE AYUDA / ACCIONES ---

  /// _generateRandomCode:
  /// Genera un ID único aleatorio basado en el timestamp actual en milisegundos.
  /// Se usa como fallback si el usuario no tiene cámara o código de barras real.
  void _generateRandomCode() {
    final timestamp = DateTime.now().millisecondsSinceEpoch.toString();
    final uniqueId = 'PROD-${timestamp.substring(timestamp.length - 8)}';
    setState(() {
      _idController.text = uniqueId;
    });
  }

  /// _submitForm:
  /// Valida todas las restricciones del formulario y guarda los datos en el Provider.
  void _submitForm() {
    // Si la validación local de Flutter (validators) falla, detenemos la ejecución.
    if (!_formKey.currentState!.validate()) return;

    // listen: false es obligatorio al invocar métodos en Providers fuera del método build
    // para evitar reconstrucciones de bucles infinitos durante operaciones de guardado.
    final inventory = Provider.of<InventoryProvider>(context, listen: false);
    final String code = _idController.text.trim();

    // VALIDACIÓN: Código Duplicado al Crear
    // Si estamos creando y el código ya existe en el inventario, ofrecemos sumarle stock.
    if (!_isEditing && inventory.getProductById(code) != null) {
      showDialog(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Producto Duplicado'),
          content: Text('Ya existe un producto con el código "$code". ¿Deseas sumar la cantidad a ese producto en lugar de crear uno nuevo?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Cancelar', style: TextStyle(color: Colors.grey)),
            ),
            TextButton(
              onPressed: () async {
                final navigator = Navigator.of(context);
                final messenger = ScaffoldMessenger.of(context);
                navigator.pop(); // Cierra el diálogo
                
                final existing = inventory.getProductById(code)!;
                // Sumamos la cantidad ingresada al stock actual del producto ya existente
                final updatedProduct = existing.copyWith(
                  quantity: existing.quantity + _quantity,
                );
                await inventory.updateProduct(updatedProduct);
                
                if (mounted) {
                  navigator.pop(); // Volver al dashboard
                  messenger.showSnackBar(
                    SnackBar(
                      content: Text('Se añadieron $_quantity unidades a "${existing.name}"'),
                      behavior: SnackBarBehavior.floating,
                    ),
                  );
                }
              },
              child: const Text('Añadir Stock', style: TextStyle(color: Colors.indigo)),
            ),
          ],
        ),
      );
      return;
    }

    // Instanciación del modelo Product con los datos validados del formulario
    final product = Product(
      id: code,
      name: _nameController.text.trim(),
      quantity: _quantity,
      minStock: _minStock,
      category: _categoryController.text.trim().isEmpty ? 'General' : _categoryController.text.trim(),
      price: double.tryParse(_priceController.text.trim()) ?? 0.0,
      registrationDate: _registrationDate,
    );

    // Guardar cambios o agregar según el modo de la pantalla
    if (_isEditing) {
      inventory.updateProduct(product);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Producto actualizado con éxito'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } else {
      inventory.addProduct(product);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Producto registrado con éxito'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }

    Navigator.of(context).pop(); // Retorna al Dashboard
  }

  /// _confirmDeleteProduct:
  /// Muestra un cuadro de confirmación y elimina físicamente el producto en edición.
  void _confirmDeleteProduct(BuildContext context, InventoryProvider inventory) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Confirmar eliminación'),
          content: Text('¿Estás seguro de que deseas eliminar "${widget.product!.name}" de tu inventario?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Cancelar', style: TextStyle(color: Colors.grey)),
            ),
            TextButton(
              onPressed: () async {
                final navigator = Navigator.of(context);
                final messenger = ScaffoldMessenger.of(context);
                navigator.pop(); // Cierra el diálogo
                
                await inventory.deleteProduct(widget.product!.id);
                
                if (mounted) {
                  navigator.pop(); // Cierra la pantalla de edición volviendo al Dashboard
                  messenger.showSnackBar(
                    SnackBar(
                      content: Text('Producto "${widget.product!.name}" eliminado'),
                      behavior: SnackBarBehavior.floating,
                    ),
                  );
                }
              },
              child: const Text('Eliminar', style: TextStyle(color: Colors.red)),
            ),
          ],
        );
      },
    );
  }

  // --- MÉTODO BUILD ---
  // Define la interfaz de usuario de la pantalla de forma declarativa.
  @override
  Widget build(BuildContext context) {
    // Al usar listen: true (por defecto al no poner listen: false), el widget reconstruye
    // su interfaz si cambian las categorías existentes en el proveedor.
    final inventory = Provider.of<InventoryProvider>(context);
    final existingCategories = inventory.categories;

    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditing ? 'Editar Producto' : 'Nuevo Producto'),
        actions: _isEditing
            ? [
                IconButton(
                  icon: const Icon(Icons.delete_outline, color: Colors.redAccent),
                  tooltip: 'Eliminar Producto',
                  onPressed: () => _confirmDeleteProduct(context, inventory),
                ),
              ]
            : null,
      ),
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Form(
            key: _formKey, // Enlazamos la llave global al widget Form
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // CAMPO: Código Único / QR
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _idController,
                        enabled: !_isEditing, // Deshabilitar la edición del ID del producto
                        decoration: InputDecoration(
                          labelText: 'Código Único / QR',
                          hintText: 'Escanea o escribe un código',
                          prefixIcon: const Icon(Icons.qr_code),
                          suffixIcon: _isEditing 
                              ? null 
                              : IconButton(
                                  icon: const Icon(Icons.auto_awesome),
                                  tooltip: 'Generar código automático',
                                  onPressed: _generateRandomCode,
                                ),
                        ),
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) {
                            return 'Por favor ingresa un código único';
                          }
                          return null;
                        },
                      ),
                    ),
                    // BOTÓN: Escáner QR de Cámara
                    if (!_isEditing) ...[
                      const SizedBox(width: 8),
                      SizedBox(
                        height: 58,
                        child: ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.indigo[50],
                            foregroundColor: Colors.indigo,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          onPressed: () async {
                            // Abre la cámara y espera el código QR asíncronamente
                            final code = await Navigator.of(context).push<String>(
                              MaterialPageRoute(
                                builder: (_) => const QrScannerScreen(returnCodeOnly: true),
                              ),
                            );
                            if (code != null && code.isNotEmpty) {
                              setState(() {
                                _idController.text = code;
                              });
                            }
                          },
                          child: const Icon(Icons.qr_code_scanner, size: 24),
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 16),

                // CAMPO: Nombre del Producto
                TextFormField(
                  controller: _nameController,
                  decoration: const InputDecoration(
                    labelText: 'Nombre del Producto',
                    hintText: 'Ej. Detergente Líquido',
                    prefixIcon: Icon(Icons.shopping_bag_outlined),
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Por favor ingresa el nombre';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),

                // CAMPO: Categoría (Campo de texto + Chips de Selección Rápida)
                TextFormField(
                  controller: _categoryController,
                  decoration: const InputDecoration(
                    labelText: 'Categoría',
                    hintText: 'Ej. Limpieza, Alimentos...',
                    prefixIcon: Icon(Icons.label_outline),
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Por favor ingresa o selecciona una categoría';
                    }
                    return null;
                  },
                ),
                // Muestra chips con las categorías existentes para agilizar la entrada de datos
                if (existingCategories.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  SizedBox(
                    height: 38,
                    child: ListView.builder(
                      scrollDirection: Axis.horizontal,
                      itemCount: existingCategories.length,
                      itemBuilder: (context, index) {
                        final cat = existingCategories[index];
                        return Padding(
                          padding: const EdgeInsets.only(right: 8.0),
                          child: ActionChip(
                            label: Text(
                              cat,
                              style: TextStyle(
                                fontSize: 12,
                                color: Colors.indigo[700],
                              ),
                            ),
                            backgroundColor: Colors.indigo[50],
                            side: BorderSide(color: Colors.indigo[100]!),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                            onPressed: () {
                              setState(() {
                                _categoryController.text = cat; // Copia el chip presionado al campo de texto
                              });
                            },
                          ),
                        );
                      },
                    ),
                  ),
                ],
                const SizedBox(height: 16),

                // CAMPO: Precio Unitario
                TextFormField(
                  controller: _priceController,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(
                    labelText: 'Precio Unitario',
                    hintText: '0.00',
                    prefixIcon: Icon(Icons.attach_money),
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Por favor ingresa un precio';
                    }
                    if (double.tryParse(value) == null) {
                      return 'Por favor ingresa un valor numérico válido';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 24),

                // CONTROLES: Cantidad en Inventario
                const Text(
                  'Cantidad en Inventario',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: Color(0xFF111827)),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    _buildCounterButton(Icons.remove, () {
                      if (_quantity > 0) setState(() => _quantity--);
                    }),
                    Container(
                      width: 80,
                      alignment: Alignment.center,
                      child: Text(
                        '$_quantity',
                        style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                      ),
                    ),
                    _buildCounterButton(Icons.add, () {
                      setState(() => _quantity++);
                    }),
                  ],
                ),
                const SizedBox(height: 24),

                // CONTROLES: Stock Mínimo de Alerta
                const Text(
                  'Stock Mínimo de Alerta',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: Color(0xFF111827)),
                ),
                const SizedBox(height: 4),
                Text(
                  'La aplicación te alertará visualmente cuando el stock baje de esta cantidad.',
                  style: TextStyle(fontSize: 12, color: Colors.grey[500]),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    _buildCounterButton(Icons.remove, () {
                      if (_minStock > 0) setState(() => _minStock--);
                    }),
                    Container(
                      width: 80,
                      alignment: Alignment.center,
                      child: Text(
                        '$_minStock',
                        style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                      ),
                    ),
                    _buildCounterButton(Icons.add, () {
                      setState(() => _minStock++);
                    }),
                  ],
                ),
                const SizedBox(height: 32),

                // BOTÓN DE ACCIÓN PRINCIPAL (Guardar/Registrar)
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: _submitForm,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.save_outlined),
                        const SizedBox(width: 8),
                        Text(_isEditing ? 'Guardar Cambios' : 'Registrar Producto'),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // Constructor de botones personalizados para los incrementadores/decrementadores (+ y -)
  Widget _buildCounterButton(IconData icon, VoidCallback onPressed) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.grey[100],
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.grey[200]!),
      ),
      child: IconButton(
        icon: Icon(icon, color: Colors.indigo),
        onPressed: onPressed,
      ),
    );
  }
}
