import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/product.dart';

/// CLASE: InventoryProvider
/// Esta clase extiende de ChangeNotifier (del paquete flutter/foundation).
/// Implementa el patrón Provider/State Management. Permite centralizar la lógica
/// de negocio (CRUD, carga, filtrado) y notificar a los widgets de la interfaz
/// cuando el estado cambia mediante `notifyListeners()`, forzando el redibujado de la UI.
class InventoryProvider with ChangeNotifier {
  // --- VARIABLES DE ESTADO PRIVADAS ---
  // El prefijo "_" en Dart indica que las variables son privadas y solo accesibles en este archivo.
  List<Product> _products = [];          // Lista interna de productos en memoria
  bool _isLoading = true;                // Indica si se están cargando los datos desde almacenamiento local
  String _searchQuery = '';              // Texto buscado por el usuario para filtrar
  String _selectedCategory = '';         // Categoría seleccionada por el usuario para filtrar

  // Clave constante utilizada para almacenar los productos en SharedPreferences.
  static const String _storageKey = 'inventario_qr_products';

  // --- CONSTRUCTOR ---
  // Se ejecuta automáticamente al crear una instancia de la clase.
  // Inicia inmediatamente la carga de los productos almacenados en el dispositivo.
  InventoryProvider() {
    loadProducts();
  }

  // --- GETTERS ---
  // Permiten acceder a las variables privadas desde fuera de la clase de manera segura (solo lectura).
  List<Product> get products => _products;
  bool get isLoading => _isLoading;
  String get searchQuery => _searchQuery;
  String get selectedCategory => _selectedCategory;

  // --- MÉTODOS DE FILTRADO (PROPIEDADES COMPUTADAS) ---

  /// filteredProducts:
  /// Retorna la lista de productos que coinciden tanto con el texto de búsqueda (nombre o id)
  /// como con la categoría seleccionada por el usuario.
  /// - `where()` actúa como un filtro.
  /// - `contains()` verifica si un string contiene a otro.
  List<Product> get filteredProducts {
    return _products.where((product) {
      final matchesSearch = product.name.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          product.id.toLowerCase().contains(_searchQuery.toLowerCase());
      final matchesCategory = _selectedCategory.isEmpty || product.category == _selectedCategory;
      return matchesSearch && matchesCategory;
    }).toList();
  }

  /// lowStockProducts:
  /// Retorna únicamente los productos cuyo stock actual sea igual o menor a su stock mínimo.
  /// Hace uso del getter computado `isLowStock` definido en el modelo `Product`.
  List<Product> get lowStockProducts {
    return _products.where((product) => product.isLowStock).toList();
  }

  /// categories:
  /// Extrae una lista ordenada y sin duplicados (Set) de todas las categorías
  /// presentes en la lista actual de productos. Excluye valores vacíos.
  List<String> get categories {
    final Set<String> uniqueCategories = {};
    for (var product in _products) {
      if (product.category.isNotEmpty) {
        uniqueCategories.add(product.category);
      }
    }
    return uniqueCategories.toList()..sort(); // Convierte a lista y la ordena alfabéticamente
  }

  // --- ESTADÍSTICAS COMPUTADAS ---

  /// totalProductsCount: Cantidad total de tipos de productos registrados
  int get totalProductsCount => _products.length;
  
  /// totalStockItems: Cantidad total de unidades de productos sumadas en inventario
  /// - `fold()` reduce la lista a un único valor acumulador partiendo desde 0.
  int get totalStockItems {
    return _products.fold(0, (sum, item) => sum + item.quantity);
  }

  /// totalInventoryValue: Valor monetario total de todo el inventario (precio * cantidad)
  /// - `fold()` suma el resultado de multiplicar precio por cantidad de cada producto.
  double get totalInventoryValue {
    return _products.fold(0.0, (sum, item) => sum + (item.price * item.quantity));
  }

  // --- MÉTODOS PARA ACTUALIZAR FILTROS (MUTADORES) ---

  /// setSearchQuery: Actualiza el término de búsqueda y notifica a los widgets
  void setSearchQuery(String query) {
    _searchQuery = query;
    notifyListeners(); // Notifica a los consumidores para redibujar la UI
  }

  /// setSelectedCategory: Cambia la categoría de filtrado activa y notifica a los widgets
  void setSelectedCategory(String category) {
    _selectedCategory = category;
    notifyListeners(); // Notifica a los consumidores para redibujar la UI
  }

  // --- PERSISTENCIA DE DATOS (SHARED PREFERENCES) ---

  /// loadProducts:
  /// Lee y deserializa la lista de productos guardada localmente de manera asíncrona.
  /// - `await` detiene la ejecución hasta recibir el resultado del almacenamiento físico.
  /// - `jsonDecode()` convierte el String JSON de vuelta a objetos en memoria (Mapas).
  /// - `map()` transforma cada Mapa a una instancia del modelo `Product` mediante `Product.fromJson`.
  Future<void> loadProducts() async {
    _isLoading = true;
    notifyListeners(); // Muestra el indicador de carga en pantalla
    try {
      final prefs = await SharedPreferences.getInstance();
      final productsJson = prefs.getString(_storageKey);
      if (productsJson != null) {
        final List<dynamic> decodedList = jsonDecode(productsJson);
        _products = decodedList.map((item) => Product.fromJson(item)).toList();
        // Ordena los productos para que los últimos agregados aparezcan primero
        _products.sort((a, b) => b.registrationDate.compareTo(a.registrationDate));
      }
    } catch (e) {
      if (kDebugMode) {
        print('Error cargando productos: $e');
      }
    } finally {
      _isLoading = false;
      notifyListeners(); // Oculta la carga y muestra la lista en la UI
    }
  }

  /// _saveProducts:
  /// Convierte la lista actual de productos en memoria a JSON y la guarda físicamente.
  /// - `jsonEncode()` serializa la lista de objetos `Product` (convertidos previamente a Mapas con `.toJson()`)
  ///   a una cadena de texto (String) compatible con SharedPreferences.
  Future<void> _saveProducts() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final String encodedList = jsonEncode(_products.map((p) => p.toJson()).toList());
      await prefs.setString(_storageKey, encodedList);
    } catch (e) {
      if (kDebugMode) {
        print('Error guardando productos: $e');
      }
    }
  }

  // --- OPERACIONES CRUD (CREAR, LEER, ACTUALIZAR, ELIMINAR) ---

  /// getProductById:
  /// Busca un producto específico por su código único / QR en la lista.
  /// Retorna `null` si no lo encuentra.
  Product? getProductById(String id) {
    try {
      return _products.firstWhere((p) => p.id == id);
    } catch (_) {
      return null;
    }
  }

  /// addProduct:
  /// Agrega un nuevo producto al inventario.
  /// - Si el código ID ya existe, suma la cantidad ingresada a la cantidad existente (fusión de stock).
  /// - Si es un producto nuevo, lo añade a la lista.
  /// - Guarda localmente los datos e informa a la UI para actualizarse.
  Future<void> addProduct(Product product) async {
    final existingIndex = _products.indexWhere((p) => p.id == product.id);
    if (existingIndex >= 0) {
      // Suma de stock del producto ya existente
      final existingProduct = _products[existingIndex];
      _products[existingIndex] = existingProduct.copyWith(
        quantity: existingProduct.quantity + product.quantity,
        name: product.name.isNotEmpty ? product.name : existingProduct.name,
        price: product.price > 0 ? product.price : existingProduct.price,
        category: product.category.isNotEmpty ? product.category : existingProduct.category,
      );
    } else {
      // Agregar producto nuevo
      _products.add(product);
    }
    // Ordenar y guardar
    _products.sort((a, b) => b.registrationDate.compareTo(a.registrationDate));
    notifyListeners();
    await _saveProducts();
  }

  /// updateProduct:
  /// Sobrescribe la información de un producto existente en base a su código ID.
  Future<void> updateProduct(Product product) async {
    final index = _products.indexWhere((p) => p.id == product.id);
    if (index >= 0) {
      _products[index] = product;
      _products.sort((a, b) => b.registrationDate.compareTo(a.registrationDate));
      notifyListeners();
      await _saveProducts();
    }
  }

  /// deleteProduct:
  /// Elimina por completo un producto de la lista mediante su código ID.
  Future<void> deleteProduct(String id) async {
    _products.removeWhere((p) => p.id == id);
    notifyListeners();
    await _saveProducts();
  }

  /// deleteCategory:
  /// Elimina una categoría completa de la aplicación.
  /// - Si `deleteProducts` es `true`: Se eliminan todos los productos asignados a esta categoría.
  /// - Si `deleteProducts` es `false`: Se conserva la lista de productos y se les reasigna la categoría por defecto 'General'.
  Future<void> deleteCategory(String categoryName, {required bool deleteProducts}) async {
    if (deleteProducts) {
      // Borrado en cascada
      _products.removeWhere((p) => p.category == categoryName);
    } else {
      // Reasignación para no perder los productos
      for (var i = 0; i < _products.length; i++) {
        if (_products[i].category == categoryName) {
          _products[i] = _products[i].copyWith(category: 'General');
        }
      }
    }
    // Si la categoría seleccionada actualmente en el filtro es la eliminada, limpiamos el filtro.
    if (_selectedCategory == categoryName) {
      _selectedCategory = '';
    }
    notifyListeners();
    await _saveProducts();
  }
}
