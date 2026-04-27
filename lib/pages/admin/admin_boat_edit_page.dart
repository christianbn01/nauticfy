import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../models/boat_model.dart';
import '../../providers/boat_provider.dart';
import '../../widgets/primary_button.dart';
import '../../widgets/custom_text_field.dart';
import '../../providers/category_provider.dart';

class AdminBoatEditPage extends StatefulWidget {
  const AdminBoatEditPage({super.key});

  @override
  State<AdminBoatEditPage> createState() => _AdminBoatEditPageState();
}

class _AdminBoatEditPageState extends State<AdminBoatEditPage> {
  final _formKey = GlobalKey<FormState>();

  late TextEditingController idController;
  late TextEditingController nameController;
  late TextEditingController priceController;
  late TextEditingController categoryController;
  late TextEditingController licenseController;
  late TextEditingController portNameController;
  late TextEditingController capacityController;
  late TextEditingController depositController;

  final List<String> availableAssets = [
    'assets/images/boats/catamaran.jpg',
    'assets/images/boats/catamaran2.jpg',
    'assets/images/boats/velero.jpg',
    'assets/images/boats/velero2.jpg',
    'assets/images/boats/yate.jpg',
    'assets/images/boats/yate2.jpg',
    'assets/images/boats/lancha.jpg',
  ];

  List<String> selectedAssets = [];
  bool _isInit = true;
  Boat? editingBoat;

  @override
  void initState() {
    super.initState();
    idController = TextEditingController();
    nameController = TextEditingController();
    priceController = TextEditingController();
    categoryController = TextEditingController();
    licenseController = TextEditingController();
    portNameController = TextEditingController();
    capacityController = TextEditingController();
    depositController = TextEditingController();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_isInit) {
      final boatArg = ModalRoute.of(context)?.settings.arguments;

      if (boatArg is Boat) {
        editingBoat = boatArg;
        idController.text = editingBoat!.id;
        nameController.text = editingBoat!.name;
        priceController.text = editingBoat!.pricePerDay.toString();
        categoryController.text = editingBoat!.category;
        licenseController.text = editingBoat!.requiredLicense;
        portNameController.text = editingBoat!.portName;
        capacityController.text = editingBoat!.capacity.toString();
        depositController.text = editingBoat!.depositAmount.toString();
        selectedAssets = List.from(editingBoat!.images);
      }
      _isInit = false;
    }
  }

  void _showAddCategoryDialog() {
    final controller = TextEditingController();
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Nueva Categoría'),
        content: TextField(
          controller: controller,
          decoration: const InputDecoration(hintText: 'Ej: Moto de agua'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancelar')),
          ElevatedButton(
            onPressed: () async {
              final categoryName = controller.text.trim();
              if (categoryName.isNotEmpty) {
                final navigator = Navigator.of(context);
                final provider = context.read<CategoryProvider>();
                await provider.addCategory(categoryName);
                navigator.pop();
              }
            },
            child: const Text('Guardar'),
          ),
        ],
      ),
    );
  }

  Future<void> saveBoat() async {
    if (!_formKey.currentState!.validate()) return;

    if (selectedAssets.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Selecciona al menos una imagen')),
      );
      return;
    }

    final boatProvider = context.read<BoatProvider>();

    final boatData = Boat(
      id: idController.text.trim().toUpperCase(),
      name: nameController.text.trim(),
      category: categoryController.text.trim(),
      pricePerDay: double.tryParse(priceController.text) ?? 0,
      requiredLicense: licenseController.text.trim(),
      capacity: int.tryParse(capacityController.text) ?? 0,
      portName: portNameController.text.trim(),
      images: selectedAssets,
      location: editingBoat?.location ?? const GeoPoint(0, 0),
      depositAmount: double.tryParse(depositController.text) ?? 0,
      isAvailable: editingBoat?.isAvailable ?? true,
      ratingAvg: editingBoat?.ratingAvg ?? 0.0,
    );

    try {
      if (editingBoat == null) {
        await FirebaseFirestore.instance
            .collection('boats')
            .doc(boatData.id)
            .set(boatData.toMap());
      } else {
        await FirebaseFirestore.instance
            .collection('boats')
            .doc(boatData.id)
            .update(boatData.toMap());
      }

      await boatProvider.fetchBoats();

      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(editingBoat == null ? '¡Barco creado!' : '¡Cambios guardados!'),
            backgroundColor: const Color(0xFF36A98C),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error al guardar: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final categoryProvider = context.watch<CategoryProvider>();
    final boatProvider = context.watch<BoatProvider>();
    final theme = Theme.of(context);
    final matriculaRegex = RegExp(r'^[1-9]ª-[A-Z]{2}-[0-9]+-[0-9]+-[0-9]{2}$');

    return Scaffold(
      appBar: AppBar(
        title: Text(editingBoat == null ? 'Nuevo Barco' : 'Editar Barco'),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CustomTextField(
                controller: idController,
                labelText: 'Matrícula',
                hintText: 'Ej: 6ª-BA-2-123-24',
                enabled: editingBoat == null,
                prefixIcon: Icons.badge,
                validator: (v) {
                  if (v == null || v.isEmpty) return 'Campo obligatorio';
                  if (!matriculaRegex.hasMatch(v.toUpperCase())) {
                    return 'Formato no válido (Ej: 6ª-BA-2-123-24)';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              CustomTextField(
                controller: nameController,
                labelText: 'Nombre del Barco',
                hintText: 'Introduce el nombre',
                prefixIcon: Icons.directions_boat,
                validator: (v) => v!.isEmpty ? 'Campo obligatorio' : null,
              ),
              const SizedBox(height: 16),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: CustomTextField(
                      controller: priceController,
                      labelText: 'Precio/Día',
                      hintText: '0.00',
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      prefixIcon: Icons.euro,
                      validator: (v) {
                        if (v == null || v.isEmpty) return 'Campo obligatorio';
                        final n = double.tryParse(v);
                        if (n == null) return 'Solo se admiten números';
                        if (n <= 0) return 'Debe ser mayor a 0';
                        return null;
                      },
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: CustomTextField(
                      controller: depositController,
                      labelText: 'Fianza',
                      hintText: '0.00',
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      prefixIcon: Icons.security,
                      validator: (v) {
                        if (v == null || v.isEmpty) return 'Campo obligatorio';
                        final n = double.tryParse(v);
                        if (n == null) return 'Solo se admiten números';
                        if (n <= 0) return 'Debe ser mayor a 0';
                        return null;
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        DropdownButtonFormField<String>(
                          initialValue: categoryController.text.isEmpty ? null : categoryController.text,
                          decoration: const InputDecoration(
                            labelText: 'Categoría',
                            prefixIcon: Icon(Icons.category, color: Colors.blueGrey),
                            border: OutlineInputBorder(),
                            contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 15),
                          ),
                          items: categoryProvider.categories.map((cat) {
                            return DropdownMenuItem(value: cat.name, child: Text(cat.name));
                          }).toList(),
                          onChanged: (val) => setState(() => categoryController.text = val!),
                          validator: (v) => v == null ? 'Campo obligatorio' : null,
                        ),
                        TextButton.icon(
                          onPressed: _showAddCategoryDialog,
                          icon: const Icon(Icons.add, size: 18),
                          label: const Text('Añadir nueva', style: TextStyle(fontSize: 12)),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: CustomTextField(
                      controller: capacityController,
                      labelText: 'Capacidad',
                      hintText: 'Ej: 6',
                      keyboardType: TextInputType.number,
                      prefixIcon: Icons.people,
                      validator: (v) {
                        if (v == null || v.isEmpty) return 'Campo obligatorio';
                        final n = int.tryParse(v);
                        if (n == null) return 'Solo se admiten números';
                        if (n <= 0) return 'Debe ser mayor a 0';
                        return null;
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: CustomTextField(
                      controller: licenseController,
                      labelText: 'Licencia',
                      hintText: 'PNB, PER...',
                      prefixIcon: Icons.assignment_ind,
                      validator: (v) => v!.isEmpty ? 'Campo obligatorio' : null,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: CustomTextField(
                      controller: portNameController,
                      labelText: 'Puerto Base',
                      hintText: 'Nombre del puerto',
                      prefixIcon: Icons.anchor,
                      validator: (v) => v!.isEmpty ? 'Campo obligatorio' : null,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              const Text(
                "Selecciona imágenes del catálogo:",
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
              ),
              const SizedBox(height: 12),
              _buildAssetsGallery(theme),
              const SizedBox(height: 32),
              PrimaryButton(
                text: editingBoat == null ? 'REGISTRAR BARCO' : 'GUARDAR CAMBIOS',
                onPressed: saveBoat,
                isLoading: boatProvider.isLoading,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAssetsGallery(ThemeData theme) {
    return SizedBox(
      height: 130,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        itemCount: availableAssets.length,
        itemBuilder: (context, index) {
          final path = availableAssets[index];
          final isSelected = selectedAssets.contains(path);

          return GestureDetector(
            onTap: () {
              setState(() {
                isSelected ? selectedAssets.remove(path) : selectedAssets.add(path);
              });
            },
            child: Container(
              margin: const EdgeInsets.only(right: 12),
              width: 100,
              child: Column(
                children: [
                  Container(
                    width: 100,
                    height: 100,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: isSelected ? theme.colorScheme.primary : Colors.grey.shade300,
                        width: isSelected ? 3 : 1,
                      ),
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(9),
                      child: Stack(
                        children: [
                          Image.asset(path, width: 100, height: 100, fit: BoxFit.cover),
                          if (isSelected)
                            Positioned(
                              right: 4,
                              top: 4,
                              child: Container(
                                decoration: BoxDecoration(
                                  color: theme.colorScheme.primary,
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(Icons.check, color: Colors.white, size: 18),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  @override
  void dispose() {
    idController.dispose();
    nameController.dispose();
    priceController.dispose();
    categoryController.dispose();
    licenseController.dispose();
    portNameController.dispose();
    capacityController.dispose();
    depositController.dispose();
    super.dispose();
  }
}