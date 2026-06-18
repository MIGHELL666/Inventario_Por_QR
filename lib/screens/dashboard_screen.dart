import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../providers/inventory_provider.dart';
import '../models/product.dart';
import 'product_form_screen.dart';
import 'qr_scanner_screen.dart';

/// CLASE: DashboardScreen (StatefulWidget)
/// Es la pantalla principal de la aplicación. Es un StatefulWidget debido a que maneja
/// estados locales visuales como la consulta del buscador y el interruptor para ver
/// productos con stock bajo.
class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  // --- CONTROLADORES Y FORMATOS ---
  final TextEditingController _searchController =
      TextEditingController(); // Controla la barra de búsqueda en la UI
  final NumberFormat _currencyFormat = NumberFormat.simpleCurrency(
    decimalDigits: 2,
  ); // Formatea precios a formato de moneda (ej: $15.50)
  bool _showOnlyLowStock =
      false; // Estado local: Filtro para mostrar solo stock bajo (True/False)

  // --- LIFECYCLE: dispose ---
  // Liberamos recursos de memoria destruyendo el buscador cuando la pantalla deje de usarse.
  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  // --- MÉTODO BUILD ---
  // Diseña de forma declarativa toda la pantalla de inicio
  @override
  Widget build(BuildContext context) {
    // Escucha activamente los cambios del InventoryProvider.
    // Cada vez que el provider llame a notifyListeners(), este build se volverá a ejecutar de inmediato.
    final inventory = Provider.of<InventoryProvider>(context);

    // Filtrado de productos final a nivel de vista
    final displayProducts = _showOnlyLowStock
        ? inventory.filteredProducts.where((p) => p.isLowStock).toList()
        : inventory.filteredProducts;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Mi Inventario QR'),
        actions: [
          // Botón para refrescar/cargar de nuevo los productos desde SharedPreferences
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'Sincronizar / Cargar',
            onPressed: () => inventory.loadProducts(),
          ),
        ],
      ),
      // Muestra una barra de carga circular si el provider está procesando la carga de persistencia local.
      body: inventory.isLoading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: () => inventory
                  .loadProducts(), // Gesto de arrastrar hacia abajo para recargar
              child: CustomScrollView(
                // CustomScrollView permite crear scroll dinámico unificado combinando múltiples listas y cuadrículas (Slivers).
                slivers: [
                  // SLIVER 1: Panel de Estadísticas Generales
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Resumen General',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF111827),
                            ),
                          ),
                          const SizedBox(height: 12),
                          _buildStatsGrid(
                            inventory,
                          ), // Retorna la lista horizontal de estadísticas
                        ],
                      ),
                    ),
                  ),

                  // SLIVER 2: Buscador y Filtros
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16.0),
                      child: Column(
                        children: [
                          // Barra de búsqueda en tiempo real
                          TextField(
                            controller: _searchController,
                            onChanged: (val) => inventory.setSearchQuery(
                              val,
                            ), // Actualiza el filtro en el Provider
                            decoration: InputDecoration(
                              hintText: 'Buscar por nombre o código QR...',
                              prefixIcon: const Icon(
                                Icons.search,
                                color: Colors.grey,
                              ),
                              suffixIcon: _searchController.text.isNotEmpty
                                  ? IconButton(
                                      icon: const Icon(Icons.clear),
                                      onPressed: () {
                                        _searchController.clear();
                                        inventory.setSearchQuery('');
                                      },
                                    )
                                  : null,
                            ),
                          ),
                          const SizedBox(height: 12),

                          // Fila horizontal de chips de categorías
                          _buildCategoryFilterRow(inventory),
                          const SizedBox(height: 8),

                          // Banner interactivo de Alerta de Stock Bajo (solo visible si hay productos bajos de stock)
                          if (inventory.lowStockProducts.isNotEmpty)
                            InkWell(
                              onTap: () {
                                setState(() {
                                  _showOnlyLowStock =
                                      !_showOnlyLowStock; // Alterna la vista del filtro rápido
                                });
                              },
                              borderRadius: BorderRadius.circular(12),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 8,
                                ),
                                decoration: BoxDecoration(
                                  color: _showOnlyLowStock
                                      ? Colors.amber.withValues(alpha: 0.2)
                                      : Colors.amber.withValues(alpha: 0.08),
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: Colors.amber.withValues(
                                      alpha: _showOnlyLowStock ? 0.8 : 0.3,
                                    ),
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    Icon(
                                      Icons.warning_amber_rounded,
                                      color: Colors.amber[800],
                                      size: 20,
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        'Hay ${inventory.lowStockProducts.length} productos con bajo stock.',
                                        style: TextStyle(
                                          fontWeight: FontWeight.w600,
                                          color: Colors.amber[900],
                                          fontSize: 13,
                                        ),
                                      ),
                                    ),
                                    Text(
                                      _showOnlyLowStock
                                          ? 'Ver todos'
                                          : 'Filtrar',
                                      style: TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.bold,
                                        color: Colors.amber[900],
                                        decoration: TextDecoration.underline,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),

                  // SLIVER 3: Lista de Productos en pantalla
                  SliverPadding(
                    padding: const EdgeInsets.all(16.0),
                    sliver: displayProducts.isEmpty
                        ? SliverFillRemaining(
                            // Se muestra si no hay resultados en la lista final
                            hasScrollBody: false,
                            child: Center(
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(
                                    _searchController.text.isNotEmpty ||
                                            inventory
                                                .selectedCategory
                                                .isNotEmpty
                                        ? Icons.search_off
                                        : Icons.inventory_2_outlined,
                                    size: 64,
                                    color: Colors.grey[300],
                                  ),
                                  const SizedBox(height: 16),
                                  Text(
                                    _searchController.text.isNotEmpty ||
                                            inventory
                                                .selectedCategory
                                                .isNotEmpty
                                        ? 'No se encontraron productos coincidentes'
                                        : 'El inventario está vacío.',
                                    style: TextStyle(
                                      color: Colors.grey[500],
                                      fontSize: 16,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  if (_searchController.text.isEmpty &&
                                      inventory.selectedCategory.isEmpty)
                                    Text(
                                      '¡Usa el escáner QR o el formulario para agregar!',
                                      style: TextStyle(
                                        color: Colors.grey[400],
                                        fontSize: 14,
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          )
                        : SliverList(
                            // Construye dinámicamente la lista de tarjetas de producto con optimización de memoria
                            delegate: SliverChildBuilderDelegate((
                              context,
                              index,
                            ) {
                              final product = displayProducts[index];
                              return Padding(
                                padding: const EdgeInsets.only(bottom: 12.0),
                                child: _buildProductCard(
                                  context,
                                  product,
                                  inventory,
                                ),
                              );
                            }, childCount: displayProducts.length),
                          ),
                  ),
                ],
              ),
            ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(8.0),
          child: Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.grey[200],
                    foregroundColor: Colors.grey[800],
                  ),
                  icon: const Icon(Icons.add),
                  label: const Text('Agregar Manual'),
                  onPressed: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => const ProductFormScreen(),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                flex: 2,
                child: ElevatedButton.icon(
                  icon: const Icon(Icons.qr_code_scanner),
                  label: const Text('Escanear código QR'),
                  onPressed: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (context) => const QrScannerScreen(),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
  // --- SUB-WIDGETS DE LA INTERFAZ ---

  /// _buildStatsGrid:
  /// Retorna un contenedor scrollable horizontal con el estado resumido del inventario actual
  Widget _buildStatsGrid(InventoryProvider inventory) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      physics: const BouncingScrollPhysics(),
      child: Row(
        children: [
          _buildStatCard(
            'Productos',
            '${inventory.totalProductsCount}',
            Icons.category_outlined,
            const Color(0xFF4F46E5),
          ),
          const SizedBox(width: 12),
          _buildStatCard(
            'Stock Total',
            '${inventory.totalStockItems}',
            Icons.inventory_2_outlined,
            const Color(0xFF10B981),
          ),
          const SizedBox(width: 12),
          _buildStatCard(
            'Valor Total',
            _currencyFormat.format(inventory.totalInventoryValue),
            Icons.attach_money,
            Colors.blueAccent,
          ),
          const SizedBox(width: 12),
          _buildStatCard(
            'Stock Bajo',
            '${inventory.lowStockProducts.length}',
            Icons.warning_amber_rounded,
            inventory.lowStockProducts.isNotEmpty
                ? Colors.redAccent
                : Colors.grey,
          ),
        ],
      ),
    );
  }

  // Helper que construye cada tarjeta de estadísticas individuales
  Widget _buildStatCard(
    String title,
    String value,
    IconData icon,
    Color color,
  ) {
    return Container(
      width: 140,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey[100]!),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CircleAvatar(
            radius: 18,
            backgroundColor: color.withValues(alpha: 0.1),
            child: Icon(icon, color: color, size: 20),
          ),
          const SizedBox(height: 12),
          Text(
            value,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Color(0xFF111827),
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 4),
          Text(
            title,
            style: TextStyle(fontSize: 12, color: Colors.grey[500]),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }

  /// _buildCategoryFilterRow:
  /// Construye la fila horizontal con los chips de filtro por categoría.
  /// Implementa GestureDetector en cada chip para capturar longPress y abrir el flujo de borrado.
  /// Incluye un botón al final para la gestión general de categorías.
  Widget _buildCategoryFilterRow(InventoryProvider inventory) {
    final categories = ['Todas', ...inventory.categories];
    return Row(
      children: [
        Expanded(
          child: SizedBox(
            height: 40,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              itemCount: categories.length,
              itemBuilder: (context, index) {
                final cat = categories[index];
                final isSelected =
                    (cat == 'Todas' && inventory.selectedCategory.isEmpty) ||
                    (inventory.selectedCategory == cat);

                return Padding(
                  padding: const EdgeInsets.only(right: 8.0),
                  child: GestureDetector(
                    onLongPress: () {
                      // Atajo directo: Presionar prolongadamente elimina la categoría seleccionada
                      if (cat != 'Todas' && cat != 'General') {
                        _showDeleteCategoryConfirmDialog(
                          context,
                          inventory,
                          cat,
                        );
                      }
                    },
                    child: ChoiceChip(
                      label: Text(cat),
                      selected: isSelected,
                      onSelected: (selected) {
                        if (selected) {
                          inventory.setSelectedCategory(
                            cat == 'Todas' ? '' : cat,
                          );
                        }
                      },
                      selectedColor: const Color(
                        0xFF4F46E5,
                      ).withValues(alpha: 0.15),
                      checkmarkColor: const Color(0xFF4F46E5),
                      labelStyle: TextStyle(
                        color: isSelected
                            ? const Color(0xFF4F46E5)
                            : Colors.grey[600],
                        fontWeight: isSelected
                            ? FontWeight.bold
                            : FontWeight.normal,
                      ),
                      backgroundColor: Colors.white,
                      side: BorderSide(
                        color: isSelected
                            ? const Color(0xFF4F46E5)
                            : Colors.grey[200]!,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ),
        // Botón al final de la fila de chips para gestionar categorías directamente
        if (inventory.categories.isNotEmpty) ...[
          const SizedBox(width: 4),
          IconButton(
            icon: const Icon(Icons.edit_note, color: Color(0xFF4F46E5)),
            tooltip: 'Gestionar Categorías',
            onPressed: () => _showManageCategoriesDialog(context, inventory),
          ),
        ],
      ],
    );
  }

  /// _showDeleteCategoryConfirmDialog:
  /// Diálogo interactivo que le permite al usuario elegir qué hacer con los productos
  /// de una categoría que se desea eliminar. Ofrece borrado total (cascada) o reasignación a 'General'.
  void _showDeleteCategoryConfirmDialog(
    BuildContext context,
    InventoryProvider inventory,
    String categoryName,
  ) {
    if (categoryName == 'Todas' || categoryName == 'General') {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('No se puede eliminar la categoría por defecto.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Text('Eliminar categoría "$categoryName"'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '¿Qué deseas hacer con los productos de la categoría "$categoryName"?',
              ),
              const SizedBox(height: 16),
              const Text(
                'Nota: Las categorías sin productos se eliminan automáticamente del sistema.',
                style: TextStyle(fontSize: 12, color: Colors.grey),
              ),
            ],
          ),
          actionsAlignment: MainAxisAlignment.spaceBetween,
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text(
                'Cancelar',
                style: TextStyle(color: Colors.grey),
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              mainAxisSize: MainAxisSize.min,
              children: [
                // OPCIÓN A: Mover productos a "General" y conservar los registros
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.indigo[50],
                    foregroundColor: Colors.indigo,
                    elevation: 0,
                  ),
                  onPressed: () async {
                    final navigator = Navigator.of(context);
                    final messenger = ScaffoldMessenger.of(context);
                    navigator.pop();
                    await inventory.deleteCategory(
                      categoryName,
                      deleteProducts: false,
                    );
                    messenger.showSnackBar(
                      SnackBar(
                        content: Text(
                          'Categoría "$categoryName" eliminada. Los productos se movieron a "General".',
                        ),
                        behavior: SnackBarBehavior.floating,
                      ),
                    );
                  },
                  child: const Text('Quitar categoría (mover a General)'),
                ),
                const SizedBox(height: 8),
                // OPCIÓN B: Eliminar categoría y todos sus productos (Borrado en cascada)
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.red[50],
                    foregroundColor: Colors.red,
                    elevation: 0,
                  ),
                  onPressed: () async {
                    final navigator = Navigator.of(context);
                    final messenger = ScaffoldMessenger.of(context);
                    navigator.pop();
                    await inventory.deleteCategory(
                      categoryName,
                      deleteProducts: true,
                    );
                    messenger.showSnackBar(
                      SnackBar(
                        content: Text(
                          'Categoría "$categoryName" y sus productos fueron eliminados.',
                        ),
                        behavior: SnackBarBehavior.floating,
                      ),
                    );
                  },
                  child: const Text('Eliminar categoría y productos'),
                ),
              ],
            ),
          ],
        );
      },
    );
  }

  /// _showManageCategoriesDialog:
  /// Panel de administración central que enumera las categorías creadas por el usuario
  /// en formato de lista para facilitar su eliminación.
  void _showManageCategoriesDialog(
    BuildContext context,
    InventoryProvider inventory,
  ) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return StatefulBuilder(
          builder: (context, setState) {
            final categories = inventory.categories
                .where((c) => c != 'General')
                .toList();

            return AlertDialog(
              title: const Row(
                children: [
                  Icon(Icons.folder_open, color: Color(0xFF4F46E5)),
                  SizedBox(width: 8),
                  Text('Gestionar Categorías'),
                ],
              ),
              content: categories.isEmpty
                  ? const SizedBox(
                      width: 300,
                      height: 100,
                      child: Center(
                        child: Text(
                          'No hay categorías personalizadas creadas.',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: Colors.grey),
                        ),
                      ),
                    )
                  : SizedBox(
                      width: 300,
                      child: ListView.builder(
                        shrinkWrap: true,
                        itemCount: categories.length,
                        itemBuilder: (context, index) {
                          final cat = categories[index];
                          return ListTile(
                            contentPadding: EdgeInsets.zero,
                            title: Text(
                              cat,
                              style: const TextStyle(
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            trailing: IconButton(
                              icon: const Icon(
                                Icons.delete_outline,
                                color: Colors.redAccent,
                              ),
                              onPressed: () {
                                Navigator.pop(
                                  context,
                                ); // Cierra el modal de administración
                                _showDeleteCategoryConfirmDialog(
                                  context,
                                  inventory,
                                  cat,
                                ); // Abre la confirmación
                              },
                            ),
                          );
                        },
                      ),
                    ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('Cerrar'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  /// _buildProductCard:
  /// Retorna cada una de las tarjetas de producto en la lista.
  /// Envuelve la tarjeta en un widget `Dismissible` para implementar el gesto de deslizar para eliminar (swipe to delete).
  Widget _buildProductCard(
    BuildContext context,
    Product product,
    InventoryProvider provider,
  ) {
    final isLow = product.isLowStock;
    final DateFormat formatter = DateFormat(
      'dd/MM/yyyy',
    ); // Formatea la fecha al estándar latinoamericano

    return Dismissible(
      key: Key(
        product.id,
      ), // ID único crítico para que Flutter identifique el elemento en el árbol
      direction: DismissDirection
          .endToStart, // Solo permite deslizar de derecha a izquierda
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20.0),
        decoration: BoxDecoration(
          color: Colors.red[50],
          borderRadius: BorderRadius.circular(16),
        ),
        child: Icon(Icons.delete_outline, color: Colors.red[700], size: 28),
      ),
      confirmDismiss: (direction) async {
        // Cuadro de confirmación gatillado al deslizar
        return await showDialog(
          context: context,
          builder: (BuildContext context) {
            return AlertDialog(
              title: const Text('Confirmar eliminación'),
              content: Text(
                '¿Estás seguro de que deseas eliminar "${product.name}" de tu inventario?',
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(
                    context,
                  ).pop(false), // Retorna False (cancela el deslizamiento)
                  child: const Text(
                    'Cancelar',
                    style: TextStyle(color: Colors.grey),
                  ),
                ),
                TextButton(
                  onPressed: () => Navigator.of(
                    context,
                  ).pop(true), // Retorna True (continúa y borra)
                  child: const Text(
                    'Eliminar',
                    style: TextStyle(color: Colors.red),
                  ),
                ),
              ],
            );
          },
        );
      },
      onDismissed: (direction) {
        // Lógica de eliminación física al completar el gesto deslizante
        provider.deleteProduct(product.id);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Producto "${product.name}" eliminado'),
            behavior: SnackBarBehavior.floating,
          ),
        );
      },
      child: Card(
        margin: EdgeInsets.zero,
        child: InkWell(
          onTap: () {
            // Navega al formulario en modo edición al tocar la tarjeta del producto
            Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => ProductFormScreen(product: product),
              ),
            );
          },
          borderRadius: BorderRadius.circular(16),
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Row(
              children: [
                // Miniatura visual izquierda con colores reactivos al stock bajo
                Container(
                  width: 50,
                  height: 50,
                  decoration: BoxDecoration(
                    color: isLow
                        ? Colors.amber[50]
                        : const Color(0xFF4F46E5).withValues(alpha: 0.05),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    isLow ? Icons.warning_amber_rounded : Icons.inventory_2,
                    color: isLow ? Colors.amber[800] : const Color(0xFF4F46E5),
                    size: 26,
                  ),
                ),
                const SizedBox(width: 16),

                // Información Detallada del Producto
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        product.name,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF111827),
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.grey[100],
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              product.category,
                              style: TextStyle(
                                fontSize: 11,
                                color: Colors.grey[600],
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Icon(
                            Icons.qr_code,
                            size: 12,
                            color: Colors.grey[400],
                          ),
                          const SizedBox(width: 2),
                          Expanded(
                            child: Text(
                              product.id,
                              style: TextStyle(
                                fontSize: 11,
                                color: Colors.grey[500],
                                fontFamily: 'monospace',
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Registrado: ${formatter.format(product.registrationDate)}',
                        style: TextStyle(fontSize: 10, color: Colors.grey[400]),
                      ),
                    ],
                  ),
                ),

                // Cantidad de Stock y Precio del Producto
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      _currencyFormat.format(product.price),
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF111827),
                      ),
                    ),
                    const SizedBox(height: 6),
                    // Etiqueta visual indicativa de cantidad (rojo si es stock bajo, verde si es normal)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: isLow ? Colors.red[50] : Colors.green[50],
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: isLow ? Colors.red[200]! : Colors.green[200]!,
                          width: 1,
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            'Cant: ${product.quantity}',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: isLow
                                  ? Colors.red[800]
                                  : Colors.green[800],
                            ),
                          ),
                          if (isLow) ...[
                            const SizedBox(width: 4),
                            Icon(
                              Icons.arrow_downward,
                              size: 12,
                              color: Colors.red[800],
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
