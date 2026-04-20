import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../models/boat_model.dart';
import '../../providers/boat_provider.dart';
import '../../widgets/primary_button.dart';
import '../../widgets/custom_text_field.dart';

class AdminBoatEditPage extends StatefulWidget {
  final String? boatId;

  const AdminBoatEditPage({super.key, this.boatId});

  @override
  State<AdminBoatEditPage> createState() => _AdminBoatEditPageState();
}

class _AdminBoatEditPageState extends State<AdminBoatEditPage> {
  late TextEditingController idController;
  late TextEditingController nameController;
  late TextEditingController priceController;
  late TextEditingController categoryController;
  late TextEditingController licenseController;
  late TextEditingController portNameController;
  late TextEditingController capacityController;
  late TextEditingController depositController;

  // Catálogo de imágenes disponibles en assets
  final List<String> availableAssets = [
    'assets/images/boats/uno.jpg',
    'assets/images/boats/dos.jpg',
  ];

  List<String> selectedAssets = [];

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

    if (widget.boatId != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        loadBoatData();
      });
    }
  }

  void loadBoatData() {
    final boatProvider = context.read<BoatProvider>();
    final boat = boatProvider.boats.firstWhere(
          (b) => b.id == widget.boatId,
      orElse: () => Boat(
        id: '',
        name: '',
        category: '',
        requiredLicense: '',
        capacity: 0,
        pricePerDay: 0,
        depositAmount: 0,
        location: const GeoPoint(0, 0),
        portName: '',
        images: [],
        isAvailable: true,
        ratingAvg: 0.0,
      ),
    );

    if (boat.id.isNotEmpty) {
      idController.text = boat.id;
      nameController.text = boat.name;
      priceController.text = boat.pricePerDay.toString();
      categoryController.text = boat.category;
      licenseController.text = boat.requiredLicense;
      portNameController.text = boat.portName;
      capacityController.text = boat.capacity.toString();
      depositController.text = boat.depositAmount.toString();
      selectedAssets = List.from(boat.images);
    }
  }

  Future<void> saveBoat() async {
    if (idController.text.isEmpty || nameController.text.isEmpty) return;

    final boatProvider = context.read<BoatProvider>();

    final boat = Boat(
      id: widget.boatId ?? idController.text.trim(),
      name: nameController.text,
      category: categoryController.text,
      pricePerDay: double.tryParse(priceController.text) ?? 0,
      requiredLicense: licenseController.text,
      capacity: int.tryParse(capacityController.text) ?? 0,
      portName: portNameController.text,
      images: selectedAssets,
      location: const GeoPoint(0, 0),
      depositAmount: double.tryParse(depositController.text) ?? 0,
      isAvailable: true,
      ratingAvg: 0.0,
    );

    try {
      if (widget.boatId == null) {
        await FirebaseFirestore.instance
            .collection('boats')
            .doc(boat.id)
            .set(boat.toMap());
      } else {
        await FirebaseFirestore.instance
            .collection('boats')
            .doc(boat.id)
            .update(boat.toMap());
      }

      await boatProvider.fetchBoats();

      if (mounted) Navigator.pop(context);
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
    final boatProvider = context.watch<BoatProvider>();
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.boatId == null ? 'Nuevo Barco' : 'Editar Barco'),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            CustomTextField(
              controller: idController,
              labelText: 'Matrícula',
              hintText: 'Ej: 6ª-BA-2-123-24',
              enabled: widget.boatId == null,
              prefixIcon: Icons.badge,
            ),
            const SizedBox(height: 16),
            CustomTextField(
              controller: nameController,
              labelText: 'Nombre del Barco',
              hintText: 'Introduce el nombre',
              prefixIcon: Icons.directions_boat,
            ),
            const SizedBox(height: 16),

            // FILA 1: DATOS ECONÓMICOS
            Row(
              children: [
                Expanded(
                  child: CustomTextField(
                    controller: priceController,
                    labelText: 'Precio/Día',
                    hintText: '0.00',
                    keyboardType: TextInputType.number,
                    prefixIcon: Icons.euro,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: CustomTextField(
                    controller: depositController,
                    labelText: 'Fianza',
                    hintText: '0.00',
                    keyboardType: TextInputType.number,
                    prefixIcon: Icons.security,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // FILA 2: CATEGORÍA Y CAPACIDAD
            Row(
              children: [
                Expanded(
                  child: CustomTextField(
                    controller: categoryController,
                    labelText: 'Categoría',
                    hintText: 'Lancha...',
                    prefixIcon: Icons.category,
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
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // FILA 3: LICENCIA Y PUERTO
            Row(
              children: [
                Expanded(
                  child: CustomTextField(
                    controller: licenseController,
                    labelText: 'Licencia',
                    hintText: 'PNB, PER...',
                    prefixIcon: Icons.assignment_ind,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: CustomTextField(
                    controller: portNameController,
                    labelText: 'Puerto Base',
                    hintText: 'Nombre del puerto',
                    prefixIcon: Icons.anchor,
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
            SizedBox(
              height: 130, // Altura controlada
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                padding: EdgeInsets.zero, // Quitamos paddings extra
                physics: const BouncingScrollPhysics(),
                itemCount: availableAssets.length,
                itemBuilder: (context, index) {
                  final path = availableAssets[index];
                  final fileName = path.split('/').last;
                  final isSelected = selectedAssets.contains(path);

                  return GestureDetector(
                    onTap: () {
                      setState(() {
                        if (isSelected) {
                          selectedAssets.remove(path);
                        } else {
                          selectedAssets.add(path);
                        }
                      });
                    },
                    child: Container(
                      margin: const EdgeInsets.only(right: 12),
                      width: 100,
                      child: Column(
                        mainAxisSize: MainAxisSize.min, // Ajusta al contenido
                        children: [
                          Container(
                            width: 100,
                            height: 100, // Imagen siempre cuadrada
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
                                  Image.asset(
                                    path,
                                    width: 100,
                                    height: 100,
                                    fit: BoxFit.cover,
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
                                        child: const Icon(
                                          Icons.check,
                                          color: Colors.white,
                                          size: 18,
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            fileName,
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                              color: isSelected ? theme.colorScheme.primary : Colors.grey[600],
                            ),
                            maxLines: 1,
                            textAlign: TextAlign.center,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 32),
            PrimaryButton(
              text: widget.boatId == null ? 'REGISTRAR BARCO' : 'GUARDAR CAMBIOS',
              onPressed: saveBoat,
              isLoading: boatProvider.isLoading,
            ),
          ],
        ),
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