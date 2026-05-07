import 'package:flutter/material.dart';
import '../../core/config/theme/app_theme.dart';
import 'admin_inventory_page.dart';
import 'admin_user_list_page.dart';
import 'admin_user_detail_page.dart';
import 'notifications_page.dart';

// ════════════════════════════════════════════════════════════════════════════
//  AdminPanelPage — Panel de Administración
// ════════════════════════════════════════════════════════════════════════════

class AdminPanelPage extends StatefulWidget {
  const AdminPanelPage({super.key});

  @override
  State<AdminPanelPage> createState() => _AdminPanelPageState();
}

class _AdminPanelPageState extends State<AdminPanelPage>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  final List<Animation<Offset>> _slideAnimations = [];
  final List<Animation<double>> _fadeAnimations = [];

  // Los ítems se inicializan en initState para tener acceso a context
  late final List<_MenuItemData> _items;

  @override
  void initState() {
    super.initState();

    _items = [
      _MenuItemData(
        label: 'LICENCIAS',
        subtitle: 'Gestión de licencias',
        icon: Icons.verified_outlined,
        backgroundImage: 'assets/images/bg_licencias.png', // ← CAMBIA
        onPressed: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const AdminUserListPage()),
        ),
      ),
      _MenuItemData(
        label: 'PERFILES',
        subtitle: 'Usuarios y roles',
        icon: Icons.person_outline_rounded,
        backgroundImage: 'assets/images/bg_perfiles.png', // ← CAMBIA
        onPressed: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const AdminUserListPage()),
        ),
      ),
      _MenuItemData(
        label: 'INVENTARIO',
        subtitle: 'Control de activos',
        icon: Icons.inventory_2_outlined,
        backgroundImage: 'assets/images/bg_inventario.png', // ← CAMBIA
        onPressed: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const AdminInventoryPage()),
        ),
      ),
      _MenuItemData(
        label: 'NOTIFICACIONES',
        subtitle: 'Alertas del sistema',
        icon: Icons.notifications_outlined,
        backgroundImage: 'assets/images/bg_notificaciones.png', // ← CAMBIA
        onPressed: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const NotificationsPage()),
        ),
      ),
    ];

    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );

    for (int i = 0; i < _items.length; i++) {
      final start = i * 0.15;
      final end = (start + 0.55).clamp(0.0, 1.0);

      _slideAnimations.add(
        Tween<Offset>(begin: const Offset(0.0, 0.3), end: Offset.zero).animate(
          CurvedAnimation(
            parent: _controller,
            curve: Interval(start, end, curve: Curves.easeOutCubic),
          ),
        ),
      );

      _fadeAnimations.add(
        Tween<double>(begin: 0.0, end: 1.0).animate(
          CurvedAnimation(
            parent: _controller,
            curve: Interval(start, end, curve: Curves.easeIn),
          ),
        ),
      );
    }

    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [

            // ── Top Bar ───────────────────────────────────────────────
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
              child: Row(
                children: [
                  // Avatar
                  Container(
                    width: 46,
                    height: 46,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: AppColors.secondary, width: 2),
                    ),
                    child: ClipOval(
                      child: Image.asset(
                        'assets/images/admin_avatar.png', // ← CAMBIA
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => Container(
                          color: AppColors.primary.withValues(alpha: 0.08),
                          child: const Icon(Icons.person,
                              color: AppColors.primary, size: 24),
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(width: 12),

                  // Saludo
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Bienvenido',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: Colors.grey,
                          fontSize: 11,
                          letterSpacing: 0.5,
                        ),
                      ),
                      Text(
                        'Administrador', // ← CAMBIA por nombre real
                        style: theme.textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: AppColors.primary,
                          fontSize: 15,
                        ),
                      ),
                    ],
                  ),

                  const Spacer(),

                  // Logo R
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: AppColors.primary,
                      borderRadius: BorderRadius.circular(12),
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.primary.withValues(alpha: 0.25),
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: const Center(
                      child: Text(
                        'R',
                        style: TextStyle(
                          fontFamily: 'Montserrat',
                          color: Colors.white,
                          fontSize: 22,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(width: 10),

                  // Notificaciones
                  Stack(
                    clipBehavior: Clip.none,
                    children: [
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: Colors.grey.shade200),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.04),
                              blurRadius: 6,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: const Icon(Icons.notifications_outlined,
                            color: AppColors.primary, size: 22),
                      ),
                      Positioned(
                        top: 9,
                        right: 9,
                        child: Container(
                          width: 8,
                          height: 8,
                          decoration: const BoxDecoration(
                            color: AppColors.secondary,
                            shape: BoxShape.circle,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            // ── Separador accent ──────────────────────────────────────
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Row(
                children: [
                  Container(
                    width: 28,
                    height: 3,
                    decoration: BoxDecoration(
                      color: AppColors.secondary,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Container(
                    width: 8,
                    height: 3,
                    decoration: BoxDecoration(
                      color: AppColors.secondary.withValues(alpha: 0.4),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 16),

            // ── Título ────────────────────────────────────────────────
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'PANEL DE',
                    style: theme.textTheme.displayLarge?.copyWith(
                      fontSize: 26,
                      letterSpacing: 2,
                      height: 1.1,
                    ),
                  ),
                  Text(
                    'ADMINISTRACIÓN',
                    style: theme.textTheme.displayLarge?.copyWith(
                      fontSize: 26,
                      letterSpacing: 2,
                      height: 1.1,
                      color: AppColors.secondary,
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 28),

            // ── Grid 2×2 ─────────────────────────────────────────────
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: GridView.builder(
                  itemCount: _items.length,
                  physics: const NeverScrollableScrollPhysics(),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    mainAxisSpacing: 16,
                    crossAxisSpacing: 16,
                    childAspectRatio: 0.88,
                  ),
                  itemBuilder: (context, index) {
                    return FadeTransition(
                      opacity: _fadeAnimations[index],
                      child: SlideTransition(
                        position: _slideAnimations[index],
                        child: _AdminCard(data: _items[index]),
                      ),
                    );
                  },
                ),
              ),
            ),

            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }
}

// ════════════════════════════════════════════════════════════════════════════
//  _AdminCard
// ════════════════════════════════════════════════════════════════════════════

class _AdminCard extends StatefulWidget {
  const _AdminCard({required this.data});
  final _MenuItemData data;

  @override
  State<_AdminCard> createState() => _AdminCardState();
}

class _AdminCardState extends State<_AdminCard> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown:   (_) => setState(() => _pressed = true),
      onTapUp:     (_) { setState(() => _pressed = false); widget.data.onPressed(); },
      onTapCancel: ()  => setState(() => _pressed = false),
      child: AnimatedScale(
        scale: _pressed ? 0.96 : 1.0,
        duration: const Duration(milliseconds: 120),
        child: Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: _pressed ? AppColors.secondary : Colors.grey.shade200,
              width: _pressed ? 1.5 : 1.0,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.05),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
              if (_pressed)
                BoxShadow(
                  color: AppColors.secondary.withValues(alpha: 0.15),
                  blurRadius: 16,
                  offset: const Offset(0, 4),
                ),
            ],
          ),
          clipBehavior: Clip.antiAlias,
          child: Stack(
            children: [
              // Imagen de fondo
              Positioned.fill(
                child: Image.asset(
                  widget.data.backgroundImage,
                  fit: BoxFit.cover,
                  color: Colors.white.withValues(alpha: 0.82),
                  colorBlendMode: BlendMode.lighten,
                  errorBuilder: (_, __, ___) => const SizedBox.shrink(),
                ),
              ),

              // Círculo decorativo esquina
              Positioned(
                right: -20,
                top: -20,
                child: Container(
                  width: 80,
                  height: 80,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: AppColors.primary.withValues(alpha: 0.10),
                      width: 18,
                    ),
                  ),
                ),
              ),

              // Contenido
              Padding(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Icono
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: AppColors.secondary.withValues(alpha: 0.10),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: AppColors.secondary.withValues(alpha: 0.30),
                          width: 1,
                        ),
                      ),
                      child: Icon(widget.data.icon,
                          color: AppColors.secondary, size: 22),
                    ),

                    const Spacer(),

                    // Título
                    Text(
                      widget.data.label,
                      style: const TextStyle(
                        fontFamily: 'Montserrat',
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        color: AppColors.primary,
                        letterSpacing: 1.0,
                      ),
                    ),

                    const SizedBox(height: 3),

                    // Subtítulo
                    Text(
                      widget.data.subtitle,
                      style: TextStyle(
                        fontFamily: 'OpenSans',
                        fontSize: 11,
                        color: Colors.grey[600],
                      ),
                    ),

                    const SizedBox(height: 10),

                    // Línea + flecha
                    Row(
                      children: [
                        Expanded(
                          child: Container(
                            height: 1,
                            color: AppColors.secondary.withValues(alpha: 0.25),
                          ),
                        ),
                        const SizedBox(width: 6),
                        const Icon(Icons.arrow_forward_rounded,
                            color: AppColors.secondary, size: 16),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ════════════════════════════════════════════════════════════════════════════
//  Modelo de datos
// ════════════════════════════════════════════════════════════════════════════

class _MenuItemData {
  const _MenuItemData({
    required this.label,
    required this.subtitle,
    required this.icon,
    required this.backgroundImage,
    required this.onPressed,
  });

  final String label;
  final String subtitle;
  final IconData icon;
  final String backgroundImage;
  final VoidCallback onPressed;
}