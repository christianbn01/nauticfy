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
    'assets/images/boats/motodeagua.jpg',
  ];

  final List<String> _licenseOptions = [
    'Titulín',
    'PNB',
    'PER',
    'Patrón de Yate',
    'Capitán de Yate'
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

  Future<void> saveBoat() async {
    if (!_formKey.currentState!.validate()) return;

    if (selectedAssets.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Selecciona al menos una imagen')),
      );
      return;
    }

    final boatProvider = context.read<BoatProvider>();
    final String documentId = idController.text.trim().toUpperCase();

    final boatData = Boat(
      id: documentId,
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
            .doc(documentId)
            .set(boatData.toMap());
      } else {
        await FirebaseFirestore.instance
            .collection('boats')
            .doc(documentId)
            .update(boatData.toMap());
      }

      await boatProvider.fetchBoats();

      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              editingBoat == null ? '¡Barco creado!' : '¡Cambios guardados!',
              textAlign: TextAlign.center,
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
            ),
            backgroundColor: const Color(0xFF36A98C),
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            margin: EdgeInsets.only(
              bottom: MediaQuery.of(context).size.height - 190,
              left: 20,
              right: 20,
            ),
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

    final boatRegex = RegExp(r'^[1-9]ª?-[A-Z]{2}-[0-9]+-[0-9]+-[0-9]{2}$');
    final jetSkiRegex = RegExp(r'^[1-9]ª?-[A-Z]{2}-[0-9]+-[0-9]{2}$');

    final bool isJetSki = categoryController.text.toLowerCase().contains('moto') ||
        categoryController.text.toLowerCase().contains('ski');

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
                hintText: isJetSki ? 'Ej: 6ª-BA-123-24' : 'Ej: 6ª-BA-2-123-24 o 6ª-BA-123-24',
                enabled: editingBoat == null,
                prefixIcon: Icons.badge,
                validator: (v) {
                  if (v == null || v.isEmpty) return 'Obligatorio';
                  final upperValue = v.trim().toUpperCase();
                  if (!boatRegex.hasMatch(upperValue) && !jetSkiRegex.hasMatch(upperValue)) {
                    return 'Formato inválido';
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
                validator: (v) => v!.isEmpty ? 'Obligatorio' : null,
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
                      validator: (v) => (double.tryParse(v ?? '') ?? 0) <= 0 ? 'Inválido' : null,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: CustomTextField(
                      controller: depositController,
                      labelText: 'Fianza',
                      hintText: '0.00',
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      prefixIcon: Icons.security,
                      validator: (v) => (double.tryParse(v ?? '') ?? 0) <= 0 ? 'Inválido' : null,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      isExpanded: true,
                      alignment: Alignment.centerLeft,
                      initialValue: categoryController.text.isEmpty ? null : categoryController.text,
                      decoration: const InputDecoration(
                        labelText: 'Categoría',
                        prefixIcon: Icon(Icons.category, size: 20),
                        border: OutlineInputBorder(),
                        contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 12),
                        isDense: true,
                      ),
                      selectedItemBuilder: (BuildContext context) {
                        return categoryProvider.categories.map<Widget>((cat) {
                          return Text(
                            cat.name,
                            overflow: TextOverflow.ellipsis,
                            maxLines: 1,
                            style: const TextStyle(fontSize: 13),
                          );
                        }).toList();
                      },
                      items: categoryProvider.categories.map((cat) {
                        return DropdownMenuItem(
                            value: cat.name,
                            child: Text(cat.name, style: const TextStyle(fontSize: 14))
                        );
                      }).toList(),
                      onChanged: (val) {
                        setState(() {
                          categoryController.text = val!;
                        });
                      },
                      validator: (v) => v == null ? 'Requerido' : null,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: CustomTextField(
                      controller: capacityController,
                      labelText: 'Capacidad',
                      hintText: 'Ej: 6',
                      keyboardType: TextInputType.number,
                      prefixIcon: Icons.people,
                      validator: (v) => (int.tryParse(v ?? '') ?? 0) <= 0 ? 'Inválido' : null,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      isExpanded: true,
                      alignment: Alignment.centerLeft,
                      initialValue: _licenseOptions.contains(licenseController.text) ? licenseController.text : null,
                      decoration: const InputDecoration(
                        labelText: 'Licencia Requerida',
                        prefixIcon: Icon(Icons.assignment_ind, size: 20),
                        border: OutlineInputBorder(),
                        contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 12),
                        isDense: true,
                      ),
                      selectedItemBuilder: (BuildContext context) {
                        return _licenseOptions.map<Widget>((lic) {
                          return Text(
                            lic,
                            overflow: TextOverflow.ellipsis,
                            maxLines: 1,
                            style: const TextStyle(fontSize: 12),
                          );
                        }).toList();
                      },
                      items: _licenseOptions.map((lic) {
                        return DropdownMenuItem(
                          value: lic,
                          child: Text(lic, style: const TextStyle(fontSize: 13)),
                        );
                      }).toList(),
                      onChanged: (val) {
                        setState(() {
                          licenseController.text = val!;
                        });
                      },
                      validator: (v) => v == null ? 'Requerido' : null,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: CustomTextField(
                      controller: portNameController,
                      labelText: 'Puerto Base',
                      hintText: 'Nombre del puerto',
                      prefixIcon: Icons.anchor,
                      validator: (v) => v!.isEmpty ? 'Requerido' : null,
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
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAssetsGallery(ThemeData theme) {
    return SizedBox(
      height: 100,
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
              margin: const EdgeInsets.only(right: 12, bottom: 2),
              width: 90,
              alignment: Alignment.center,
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
                  alignment: Alignment.center,
                  children: [
                    Image.asset(
                        path,
                        width: double.infinity,
                        height: double.infinity,
                        fit: BoxFit.cover
                    ),
                    if (isSelected)
                      Positioned(
                        right: 4,
                        top: 4,
                        child: Container(
                          decoration: BoxDecoration(
                            color: theme.colorScheme.primary,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(Icons.check, color: Colors.white, size: 16),
                        ),
                      ),
                  ],
                ),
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