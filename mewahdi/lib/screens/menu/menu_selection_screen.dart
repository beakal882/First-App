import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_theme.dart';
import '../../core/constants/app_constants.dart';
import '../../providers/providers.dart';
import '../../models/models.dart';

// ═══════════════════════════════════════════════════════════════════════════════
//  RESTAURANT PICKER SCREEN
//  First screen — shows the three restaurants as cards with logo.
//  Tapping one navigates to RestaurantMenuScreen.
// ═══════════════════════════════════════════════════════════════════════════════
class MenuSelectionScreen extends StatefulWidget {
  final bool isHosterFlow;
  final RequestModel? request;

  const MenuSelectionScreen({
    super.key,
    required this.isHosterFlow,
    this.request,
  });

  @override
  State<MenuSelectionScreen> createState() => _MenuSelectionScreenState();
}

class _MenuSelectionScreenState extends State<MenuSelectionScreen>
    with TickerProviderStateMixin {
  late final AnimationController _entryCtrl;
  late final AnimationController _grainCtrl;

  @override
  void initState() {
    super.initState();

    SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
    ));

    _entryCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..forward();

    _grainCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 4000),
    )..repeat(reverse: true);

    context.read<MenuProvider>().init();
  }

  @override
  void dispose() {
    _entryCtrl.dispose();
    _grainCtrl.dispose();
    super.dispose();
  }

  void _onRestaurantTap(RestaurantModel restaurant) {
    context.read<MenuProvider>().setRestaurant(restaurant.id);
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => RestaurantMenuScreen(
          restaurant: restaurant,
          isHosterFlow: widget.isHosterFlow,
          request: widget.request,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final isHosterFlow = widget.isHosterFlow;
    final menu = context.watch<MenuProvider>();

    return Scaffold(
      backgroundColor: AppTheme.navy,
      body: Stack(
        children: [
          _Background(size: size, isHosterFlow: isHosterFlow),
          AnimatedBuilder(
            animation: _grainCtrl,
            builder: (_, __) => _GrainOverlay(
              opacity: 0.018 + (_grainCtrl.value * 0.010),
            ),
          ),
          SafeArea(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _AppBar(isHosterFlow: isHosterFlow, entryCtrl: _entryCtrl),
                const SizedBox(height: 8),
                FadeTransition(
                  opacity: CurvedAnimation(
                    parent: _entryCtrl,
                    curve: const Interval(0.1, 0.6, curve: Curves.easeIn),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(24, 0, 24, 20),
                    child: Text(
                      'Choose a restaurant to explore their menu.',
                      style: GoogleFonts.jost(
                        fontSize: 12,
                        fontWeight: FontWeight.w300,
                        letterSpacing: 0.3,
                        color: AppTheme.midText,
                        height: 1.5,
                      ),
                    ),
                  ),
                ),
                Expanded(
                  child: menu.restaurants.isEmpty
                      ? const Center(
                          child: CircularProgressIndicator(
                            color: AppTheme.gold,
                            strokeWidth: 1.5,
                          ),
                        )
                      : ListView.builder(
                          padding: const EdgeInsets.fromLTRB(24, 0, 24, 32),
                          itemCount: menu.restaurants.length,
                          itemBuilder: (_, i) {
                            final r = menu.restaurants[i];
                            return FadeTransition(
                              opacity: CurvedAnimation(
                                parent: _entryCtrl,
                                curve: Interval(
                                  0.15 + (i * 0.12),
                                  1.0,
                                  curve: Curves.easeOut,
                                ),
                              ),
                              child: _RestaurantCard(
                                restaurant: r,
                                onTap: () => _onRestaurantTap(r),
                              ),
                            );
                          },
                        ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ── Restaurant card ───────────────────────────────────────────────────────────
class _RestaurantCard extends StatelessWidget {
  final RestaurantModel restaurant;
  final VoidCallback onTap;

  const _RestaurantCard({required this.restaurant, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 16),
        height: 140,
        decoration: AppTheme.glassCard(radius: 24),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(24),
          child: Stack(
            children: [
              Positioned.fill(
                child: Image.asset(
                  'assets/images/restaurants/${restaurant.id}.png',
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => Container(
                    color: AppTheme.navySurface,
                    child: const Icon(Icons.restaurant_rounded,
                        color: AppTheme.gold, size: 40),
                  ),
                ),
              ),
              Positioned.fill(
                child: Container(
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.centerRight,
                      end: Alignment.centerLeft,
                      colors: [Color(0xCC050D1A), Color(0x66050D1A)],
                    ),
                  ),
                ),
              ),
              Positioned(
                left: 20,
                top: 0,
                bottom: 0,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 3),
                      decoration: BoxDecoration(
                        color: AppTheme.glassSurface,
                        borderRadius: BorderRadius.circular(6),
                        border:
                            Border.all(color: AppTheme.glassBorder, width: 0.5),
                      ),
                      child: Text(
                        restaurant.cuisine.toUpperCase(),
                        style: GoogleFonts.jost(
                          fontSize: 7,
                          fontWeight: FontWeight.w400,
                          letterSpacing: 2.0,
                          color: AppTheme.midText,
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      restaurant.name,
                      style: GoogleFonts.cormorantGaramond(
                        fontSize: 24,
                        fontWeight: FontWeight.w600,
                        color: AppTheme.white,
                        letterSpacing: 0.3,
                      ),
                    ),
                    const SizedBox(height: 4),
                    if (restaurant.isFastingFriendly)
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 2),
                        decoration: BoxDecoration(
                          color: AppTheme.successGreen.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(4),
                          border: Border.all(
                            color:
                                AppTheme.successGreen.withValues(alpha: 0.35),
                            width: 0.5,
                          ),
                        ),
                        child: Text(
                          'FASTING FRIENDLY',
                          style: GoogleFonts.jost(
                            fontSize: 7,
                            fontWeight: FontWeight.w400,
                            letterSpacing: 1.5,
                            color: AppTheme.successGreen.withValues(alpha: 0.9),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              const Positioned(
                right: 20,
                top: 0,
                bottom: 0,
                child: Icon(Icons.arrow_forward_ios_rounded,
                    color: AppTheme.gold, size: 16),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════════
//  RESTAURANT MENU SCREEN
//  Second screen — shows food items for the selected restaurant.
// ═══════════════════════════════════════════════════════════════════════════════
class RestaurantMenuScreen extends StatefulWidget {
  final RestaurantModel restaurant;
  final bool isHosterFlow;
  final RequestModel? request;

  const RestaurantMenuScreen({
    super.key,
    required this.restaurant,
    required this.isHosterFlow,
    this.request,
  });

  @override
  State<RestaurantMenuScreen> createState() => _RestaurantMenuScreenState();
}

class _RestaurantMenuScreenState extends State<RestaurantMenuScreen>
    with TickerProviderStateMixin {
  late final AnimationController _entryCtrl;
  late final AnimationController _grainCtrl;
  late final AnimationController _confirmCtrl;

  @override
  void initState() {
    super.initState();

    _entryCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    )..forward();

    _grainCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 4000),
    )..repeat(reverse: true);

    _confirmCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );
  }

  @override
  void dispose() {
    _entryCtrl.dispose();
    _grainCtrl.dispose();
    _confirmCtrl.dispose();
    super.dispose();
  }

  void _onItemSelected(MenuItemModel item) {
    context.read<MenuProvider>().selectItem(item);
    _confirmCtrl.forward();
  }

  void _onConfirm() {
    final menu = context.read<MenuProvider>();
    final selected = menu.selectedItem;
    if (selected == null) return;
    final isHosterFlow = widget.isHosterFlow;
    if (isHosterFlow) {
      Navigator.pushNamed(context, AppRoutes.hostInitiate, arguments: selected);
    } else {
      Navigator.pushNamed(context, AppRoutes.requestForm, arguments: {
        'request': widget.request,
        'menuItem': selected,
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final menu = context.watch<MenuProvider>();
    final isHosterFlow = widget.isHosterFlow;

    return Scaffold(
      backgroundColor: AppTheme.navy,
      body: Stack(
        children: [
          _Background(size: size, isHosterFlow: isHosterFlow),
          AnimatedBuilder(
            animation: _grainCtrl,
            builder: (_, __) => _GrainOverlay(
              opacity: 0.018 + (_grainCtrl.value * 0.010),
            ),
          ),
          SafeArea(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _RestaurantMenuAppBar(
                  restaurant: widget.restaurant,
                  entryCtrl: _entryCtrl,
                ),
                const SizedBox(height: 8),
                if (menu.categories.isNotEmpty)
                  FadeTransition(
                    opacity: CurvedAnimation(
                      parent: _entryCtrl,
                      curve: const Interval(0.1, 0.7, curve: Curves.easeIn),
                    ),
                    child: _CategoryChips(
                      categories: menu.categories,
                      selected: menu.selectedCategory,
                      onSelect: (cat) {
                        context.read<MenuProvider>().setCategory(cat);
                        _confirmCtrl.reverse();
                      },
                    ),
                  ),
                const SizedBox(height: 16),
                Expanded(
                  child: menu.isLoading
                      ? const Center(
                          child: CircularProgressIndicator(
                              color: AppTheme.gold, strokeWidth: 1.5),
                        )
                      : menu.filteredItems.isEmpty
                          ? _EmptyMenu()
                          : _MenuGrid(
                              items: menu.filteredItems,
                              selectedItem: menu.selectedItem,
                              restaurantId: widget.restaurant.id,
                              onSelect: _onItemSelected,
                              entryCtrl: _entryCtrl,
                            ),
                ),
                AnimatedBuilder(
                  animation: _confirmCtrl,
                  builder: (_, __) => _ConfirmBar(
                    item: menu.selectedItem,
                    progress: _confirmCtrl.value,
                    onConfirm: _onConfirm,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ── Restaurant menu app bar ───────────────────────────────────────────────────
class _RestaurantMenuAppBar extends StatelessWidget {
  final RestaurantModel restaurant;
  final AnimationController entryCtrl;

  const _RestaurantMenuAppBar(
      {required this.restaurant, required this.entryCtrl});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 12, 24, 0),
      child: FadeTransition(
        opacity: CurvedAnimation(
          parent: entryCtrl,
          curve: const Interval(0.0, 0.6, curve: Curves.easeIn),
        ),
        child: Row(
          children: [
            IconButton(
              icon: const Icon(Icons.arrow_back_ios_new_rounded,
                  color: AppTheme.gold, size: 20),
              onPressed: () => Navigator.pop(context),
            ),
            const SizedBox(width: 4),
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: Image.asset(
                'assets/images/restaurants/${restaurant.id}.png',
                width: 40,
                height: 40,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: AppTheme.navySurface,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(Icons.restaurant_rounded,
                      color: AppTheme.gold, size: 20),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    restaurant.cuisine.toUpperCase(),
                    style: GoogleFonts.jost(
                      fontSize: 9,
                      fontWeight: FontWeight.w300,
                      letterSpacing: 3.5,
                      color: AppTheme.midText,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    restaurant.name,
                    style: GoogleFonts.cormorantGaramond(
                      fontSize: 20,
                      fontWeight: FontWeight.w600,
                      color: AppTheme.white,
                      letterSpacing: 0.5,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Category chips ────────────────────────────────────────────────────────────
class _CategoryChips extends StatelessWidget {
  final List<String> categories;
  final String selected;
  final ValueChanged<String> onSelect;

  const _CategoryChips(
      {required this.categories,
      required this.selected,
      required this.onSelect});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 32,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 24),
        itemCount: categories.length,
        itemBuilder: (_, i) {
          final cat = categories[i];
          final isSelected = cat == selected;
          return GestureDetector(
            onTap: () => onSelect(cat),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 250),
              margin: const EdgeInsets.only(right: 8),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              decoration: BoxDecoration(
                color: isSelected
                    ? AppTheme.gold.withValues(alpha: 0.15)
                    : Colors.transparent,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: isSelected
                      ? AppTheme.gold.withValues(alpha: 0.5)
                      : AppTheme.midText.withValues(alpha: 0.2),
                  width: 1,
                ),
              ),
              child: Text(
                cat.toUpperCase(),
                style: GoogleFonts.jost(
                  fontSize: 9,
                  fontWeight: isSelected ? FontWeight.w500 : FontWeight.w300,
                  letterSpacing: 2.0,
                  color: isSelected ? AppTheme.gold : AppTheme.midText,
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

// ── Menu grid ─────────────────────────────────────────────────────────────────
class _MenuGrid extends StatelessWidget {
  final List<MenuItemModel> items;
  final MenuItemModel? selectedItem;
  final String restaurantId;
  final ValueChanged<MenuItemModel> onSelect;
  final AnimationController entryCtrl;

  const _MenuGrid({
    required this.items,
    required this.selectedItem,
    required this.restaurantId,
    required this.onSelect,
    required this.entryCtrl,
  });

  @override
  Widget build(BuildContext context) {
    return GridView.builder(
      padding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        mainAxisSpacing: 14,
        crossAxisSpacing: 14,
        childAspectRatio: 0.78,
      ),
      itemCount: items.length,
      itemBuilder: (_, i) {
        final item = items[i];
        final isSelected = selectedItem?.id == item.id;
        return FadeTransition(
          opacity: CurvedAnimation(
            parent: entryCtrl,
            curve: Interval(
              0.2 + (i * 0.04).clamp(0.0, 0.5),
              1.0,
              curve: Curves.easeOut,
            ),
          ),
          child: _MenuCard(
            item: item,
            isSelected: isSelected,
            restaurantId: restaurantId,
            onTap: () => onSelect(item),
          ),
        );
      },
    );
  }
}

// ── Menu card ─────────────────────────────────────────────────────────────────
class _MenuCard extends StatelessWidget {
  final MenuItemModel item;
  final bool isSelected;
  final String restaurantId;
  final VoidCallback onTap;

  const _MenuCard({
    required this.item,
    required this.isSelected,
    required this.restaurantId,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final menu = context.read<MenuProvider>();
    final eurDisplay = menu.displayEur(item.priceEtb);

    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 280),
        curve: Curves.easeOutCubic,
        decoration: BoxDecoration(
          color: isSelected ? const Color(0x1AE8A030) : const Color(0x0AFFFFFF),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected
                ? AppTheme.gold.withValues(alpha: 0.55)
                : const Color(0x1AE8A030),
            width: 1,
          ),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: AppTheme.gold.withValues(alpha: 0.18),
                    blurRadius: 24,
                    offset: const Offset(0, 6),
                  )
                ]
              : [
                  const BoxShadow(
                    color: Color(0x1A000000),
                    blurRadius: 12,
                    offset: Offset(0, 4),
                  )
                ],
        ),
        child: Stack(
          children: [
            if (isSelected)
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                child: Container(
                  height: 50,
                  decoration: BoxDecoration(
                    borderRadius: const BorderRadius.only(
                      topLeft: Radius.circular(20),
                      topRight: Radius.circular(20),
                    ),
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        AppTheme.gold.withValues(alpha: 0.10),
                        Colors.transparent,
                      ],
                    ),
                  ),
                ),
              ),
            Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Restaurant logo as food image
                  ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Image.asset(
                      'assets/images/restaurants/$restaurantId.png',
                      height: 64,
                      width: double.infinity,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => Container(
                        height: 64,
                        decoration: BoxDecoration(
                          color: AppTheme.navySurface,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(Icons.restaurant_rounded,
                            color: AppTheme.gold, size: 28),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    item.name,
                    style: GoogleFonts.cormorantGaramond(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: isSelected
                          ? AppTheme.white
                          : AppTheme.white.withValues(alpha: 0.85),
                      letterSpacing: 0.2,
                      height: 1.2,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    item.description,
                    style: GoogleFonts.jost(
                      fontSize: 9,
                      fontWeight: FontWeight.w300,
                      letterSpacing: 0.2,
                      color: AppTheme.midText,
                      height: 1.4,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const Spacer(),
                  Row(
                    children: [
                      ShaderMask(
                        shaderCallback: (bounds) =>
                            AppTheme.goldGradient.createShader(bounds),
                        child: Text(
                          eurDisplay,
                          style: GoogleFonts.cormorantGaramond(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            color: Colors.white,
                            letterSpacing: 0.3,
                          ),
                        ),
                      ),
                      const Spacer(),
                      if (item.hasSpicyOption)
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 5, vertical: 2),
                          decoration: BoxDecoration(
                            color: AppTheme.errorRed.withValues(alpha: 0.10),
                            borderRadius: BorderRadius.circular(4),
                            border: Border.all(
                              color: AppTheme.errorRed.withValues(alpha: 0.25),
                              width: 0.5,
                            ),
                          ),
                          child: Text(
                            'SPICY',
                            style: GoogleFonts.jost(
                              fontSize: 7,
                              fontWeight: FontWeight.w400,
                              letterSpacing: 1.0,
                              color: AppTheme.errorRed.withValues(alpha: 0.7),
                            ),
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
            if (isSelected)
              Positioned(
                top: 10,
                right: 10,
                child: Container(
                  width: 20,
                  height: 20,
                  decoration: BoxDecoration(
                    gradient: AppTheme.goldGradient,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: AppTheme.gold.withValues(alpha: 0.4),
                        blurRadius: 8,
                        spreadRadius: 1,
                      ),
                    ],
                  ),
                  child: const Icon(Icons.check_rounded,
                      size: 12, color: AppTheme.navy),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

// ── Confirm bar ───────────────────────────────────────────────────────────────
class _ConfirmBar extends StatelessWidget {
  final MenuItemModel? item;
  final double progress;
  final VoidCallback onConfirm;

  const _ConfirmBar(
      {required this.item, required this.progress, required this.onConfirm});

  @override
  Widget build(BuildContext context) {
    return Transform.translate(
      offset: Offset(0, (1 - progress) * 80),
      child: Opacity(
        opacity: progress,
        child: Container(
          margin: const EdgeInsets.fromLTRB(24, 8, 24, 28),
          padding: const EdgeInsets.fromLTRB(20, 16, 16, 16),
          decoration: BoxDecoration(
            color: const Color(0x0DFFFFFF),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
                color: AppTheme.gold.withValues(alpha: 0.3), width: 1),
            boxShadow: [
              BoxShadow(
                color: AppTheme.gold.withValues(alpha: 0.10),
                blurRadius: 20,
                offset: const Offset(0, -4),
              ),
            ],
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      item?.name ?? '',
                      style: GoogleFonts.cormorantGaramond(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: AppTheme.white,
                        letterSpacing: 0.3,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    if (item != null)
                      Builder(builder: (ctx) {
                        final menu = ctx.read<MenuProvider>();
                        return Text(
                          menu.displayEur(item!.priceEtb),
                          style: GoogleFonts.jost(
                            fontSize: 12,
                            fontWeight: FontWeight.w300,
                            letterSpacing: 0.5,
                            color: AppTheme.gold.withValues(alpha: 0.8),
                          ),
                        );
                      }),
                  ],
                ),
              ),
              const SizedBox(width: 16),
              GestureDetector(
                onTap: onConfirm,
                child: Container(
                  height: 46,
                  padding: const EdgeInsets.symmetric(horizontal: 22),
                  decoration: BoxDecoration(
                    gradient: AppTheme.goldGradient,
                    borderRadius: BorderRadius.circular(50),
                    boxShadow: [
                      BoxShadow(
                        color: AppTheme.gold.withValues(alpha: 0.3),
                        blurRadius: 14,
                        offset: const Offset(0, 6),
                      ),
                    ],
                  ),
                  child: Center(
                    child: Text(
                      'CONFIRM',
                      style: GoogleFonts.jost(
                        fontSize: 10,
                        fontWeight: FontWeight.w500,
                        letterSpacing: 2.5,
                        color: AppTheme.navy,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Empty menu ────────────────────────────────────────────────────────────────
class _EmptyMenu extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.restaurant_menu_rounded,
              color: AppTheme.gold, size: 40),
          const SizedBox(height: 16),
          Text(
            'No items available',
            style: GoogleFonts.cormorantGaramond(
              fontSize: 22,
              fontWeight: FontWeight.w300,
              color: AppTheme.whiteDim,
              letterSpacing: 0.5,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Try a different category.',
            style: GoogleFonts.jost(
              fontSize: 12,
              fontWeight: FontWeight.w300,
              letterSpacing: 0.3,
              color: AppTheme.midText,
            ),
          ),
        ],
      ),
    );
  }
}

// ── App bar (restaurant picker) ───────────────────────────────────────────────
class _AppBar extends StatelessWidget {
  final bool isHosterFlow;
  final AnimationController entryCtrl;

  const _AppBar({required this.isHosterFlow, required this.entryCtrl});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 12, 24, 0),
      child: FadeTransition(
        opacity: CurvedAnimation(
          parent: entryCtrl,
          curve: const Interval(0.0, 0.6, curve: Curves.easeIn),
        ),
        child: Row(
          children: [
            IconButton(
              icon: const Icon(Icons.arrow_back_ios_new_rounded,
                  color: AppTheme.gold, size: 20),
              onPressed: () => Navigator.pop(context),
            ),
            const SizedBox(width: 4),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isHosterFlow ? 'HOST SOMEONE' : 'ADDIS GIBZJA',
                  style: GoogleFonts.jost(
                    fontSize: 9,
                    fontWeight: FontWeight.w300,
                    letterSpacing: 3.5,
                    color: AppTheme.midText,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  'Choose a Restaurant',
                  style: GoogleFonts.cormorantGaramond(
                    fontSize: 22,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.white,
                    letterSpacing: 0.5,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// ── Background ────────────────────────────────────────────────────────────────
class _Background extends StatelessWidget {
  final Size size;
  final bool isHosterFlow;

  const _Background({required this.size, required this.isHosterFlow});

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: size,
      painter: _BgPainter(isHosterFlow: isHosterFlow),
    );
  }
}

class _BgPainter extends CustomPainter {
  final bool isHosterFlow;
  const _BgPainter({required this.isHosterFlow});

  @override
  void paint(Canvas canvas, Size size) {
    final bg = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          Color(0xFF0E0A04),
          Color(0xFF0A0D16),
          Color(0xFF060A14),
          Color(0xFF040C16),
        ],
        stops: [0.0, 0.35, 0.65, 1.0],
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height));
    canvas.drawRect(Rect.fromLTWH(0, 0, size.width, size.height), bg);

    final tint = Paint()
      ..shader = RadialGradient(
        center: const Alignment(0, -0.6),
        radius: 0.85,
        colors: [
          (isHosterFlow ? const Color(0xFFB06010) : const Color(0xFF0A2040))
              .withValues(alpha: 0.10),
          Colors.transparent,
        ],
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height));
    canvas.drawRect(Rect.fromLTWH(0, 0, size.width, size.height), tint);

    final bottomV = Paint()
      ..shader = LinearGradient(
        begin: Alignment.bottomCenter,
        end: Alignment.topCenter,
        colors: [
          Colors.black.withValues(alpha: 0.5),
          Colors.transparent,
        ],
      ).createShader(
          Rect.fromLTWH(0, size.height * 0.5, size.width, size.height * 0.5));
    canvas.drawRect(
        Rect.fromLTWH(0, size.height * 0.5, size.width, size.height * 0.5),
        bottomV);
  }

  @override
  bool shouldRepaint(covariant _BgPainter old) =>
      old.isHosterFlow != isHosterFlow;
}

// ── Grain overlay ─────────────────────────────────────────────────────────────
class _GrainOverlay extends StatelessWidget {
  final double opacity;
  const _GrainOverlay({required this.opacity});

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: opacity,
      child: CustomPaint(
        size: MediaQuery.of(context).size,
        painter: _GrainPainter(),
      ),
    );
  }
}

class _GrainPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = Colors.white;
    for (double x = 0; x < size.width; x += 3.5) {
      for (double y = 0; y < size.height; y += 3.5) {
        final v = ((x * 127 + y * 311) % 7);
        if (v < 1) canvas.drawCircle(Offset(x, y), 0.5, paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter _) => false;
}
