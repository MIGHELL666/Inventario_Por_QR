/// CLASE MODELO: Product
/// Representa la estructura de datos pura de un producto en nuestro inventario.
/// Es una clase inmutable (todas sus propiedades son `final`), lo cual es una buena práctica
/// en Flutter para evitar modificaciones accidentales de datos fuera del flujo del Provider.
class Product {
  // --- PROPIEDADES DEL MODELO ---
  final String id;                 // Identificador único (Código de barras o Código QR)
  final String name;               // Nombre descriptivo del producto
  final int quantity;              // Cantidad actual en stock
  final int minStock;              // Stock mínimo requerido para alertas de reabastecimiento
  final String category;           // Categoría a la que pertenece el producto
  final double price;              // Precio de venta unitario
  final DateTime registrationDate; // Fecha y hora en que se ingresó al sistema

  // --- CONSTRUCTOR ---
  // Inicializa todas las propiedades obligatorias y define un valor por defecto para minStock si no se especifica.
  Product({
    required this.id,
    required this.name,
    required this.quantity,
    this.minStock = 5,
    required this.category,
    required this.price,
    required this.registrationDate,
  });

  // --- PROPIEDADES COMPUTADAS (GETTERS) ---
  
  /// isLowStock:
  /// Retorna un booleano (true/false) que indica si el stock del producto está bajo o igual al mínimo permitido.
  /// Se ejecuta automáticamente como propiedad de lectura al ser llamada.
  bool get isLowStock => quantity <= minStock;

  // --- SERIALIZACIÓN DE DATOS (JSON) ---

  /// toJson:
  /// Convierte la instancia del objeto `Product` en un Mapa de tipo `Map<String, dynamic>`.
  /// Esto es necesario porque las API y las bases de datos locales (como SharedPreferences)
  /// no saben guardar objetos personalizados complejos directamente, por lo que convertimos
  /// el producto a tipos de datos primitivos que se serializan fácilmente a texto JSON.
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'quantity': quantity,
      'minStock': minStock,
      'category': category,
      'price': price,
      'registrationDate': registrationDate.toIso8601String(), // Las fechas se guardan como texto formateado estándar ISO
    };
  }

  /// Product.fromJson:
  /// Constructor de tipo Factory que toma un Mapa `Map<String, dynamic>` (típicamente decodificado de un JSON)
  /// y construye una instancia nueva y limpia del objeto `Product`.
  /// - `as String`, `as int`, `.toDouble()` se usan para forzar la conversión segura de tipos (Type Casting).
  factory Product.fromJson(Map<String, dynamic> json) {
    return Product(
      id: json['id'] as String,
      name: json['name'] as String,
      quantity: json['quantity'] as int,
      minStock: json['minStock'] as int? ?? 5, // Fallback en caso de que minStock venga nulo
      category: json['category'] as String,
      price: (json['price'] as num).toDouble(),
      registrationDate: DateTime.parse(json['registrationDate'] as String), // Convierte el texto ISO a un objeto DateTime de Dart
    );
  }

  // --- PATRÓN DE INMUTABILIDAD (COPYWITH) ---

  /// copyWith:
  /// Retorna una copia exacta del producto actual, pero permitiendo sobrescribir únicamente
  /// los valores específicos que pasemos como parámetro.
  /// Esto es clave para mantener la inmutabilidad de los objetos y actualizar elementos
  /// específicos en listas del Provider de forma limpia.
  /// - `??` es el operador de coalescencia nula: si el parámetro es nulo, usa el valor de la propiedad existente.
  Product copyWith({
    String? id,
    String? name,
    int? quantity,
    int? minStock,
    String? category,
    double? price,
    DateTime? registrationDate,
  }) {
    return Product(
      id: id ?? this.id,
      name: name ?? this.name,
      quantity: quantity ?? this.quantity,
      minStock: minStock ?? this.minStock,
      category: category ?? this.category,
      price: price ?? this.price,
      registrationDate: registrationDate ?? this.registrationDate,
    );
  }
}
