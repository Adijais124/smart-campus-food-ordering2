import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/models/menu_item_model.dart';
import '../../core/models/pickup_slot_model.dart';
import 'student_provider.dart';

// --- EXACT COLOR PALETTE ---
const _primary = Color(0xFFF6CA83);
const _secondary = Color(0xFFD0D38F);
const _tertiary = Color(0xFFADB993);
const _neutral = Color(0xFFC6E1ED); // Muted blue for unselected slots/inputs
const _bgSurface = Color(0xFFF8F9FA); // Soft off-white
const _heading = Color(0xFF1E293B);
const _subtitle = Color(0xFF64748B);

class OutletDetailScreen extends ConsumerStatefulWidget {
  final String outletId;
  const OutletDetailScreen({super.key, required this.outletId});

  @override
  ConsumerState<OutletDetailScreen> createState() => _OutletDetailScreenState();
}

class _OutletDetailScreenState extends ConsumerState<OutletDetailScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(currentOutletIdProvider.notifier).state = int.parse(widget.outletId);
    });
  }

  Map<String, List<MenuItemModel>> _groupMenuByCategory(List<MenuItemModel> menu) {
    final map = <String, List<MenuItemModel>>{};
    for (var item in menu) {
      map.putIfAbsent(item.category, () => []).add(item);
    }
    return map;
  }

  @override
  Widget build(BuildContext context) {
    final menuAsync = ref.watch(outletMenuProvider(widget.outletId));
    final slotsAsync = ref.watch(pickupSlotsProvider);
    final outletsAsync = ref.watch(studentOutletsProvider);

    String outletName = 'Outlet Details';
    String? photoUrl;
    String prepTime = '15';
    
    outletsAsync.whenData((outlets) {
      try {
        final outlet = outlets.firstWhere((o) => o.id.toString() == widget.outletId);
        outletName = outlet.name;
        photoUrl = outlet.photoUrl;
        prepTime = outlet.avgPrepTime.toString();
      } catch (_) {}
    });

    return Scaffold(
      backgroundColor: _bgSurface,
      body: CustomScrollView(
        slivers: [
          // 1. The Overlapping Header (Mockup Style)
          SliverAppBar(
            expandedHeight: 260,
            pinned: true,
            backgroundColor: _bgSurface,
            elevation: 0,
            scrolledUnderElevation: 0,
            leading: Padding(
              padding: const EdgeInsets.only(left: 8.0),
              child: IconButton(
                icon: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                    boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.1), blurRadius: 8)],
                  ),
                  child: const Icon(Icons.arrow_back_ios_new_rounded, color: _heading, size: 16),
                ),
                onPressed: () => context.pop(),
              ),
            ),
            flexibleSpace: FlexibleSpaceBar(
              background: Stack(
                fit: StackFit.expand,
                children: [
                  // Outlet Image Background
                  Positioned(
                    top: 0, left: 0, right: 0, bottom: 60,
                    child: Container(
                      color: _neutral.withOpacity(0.3),
                      child: photoUrl != null
                          ? Image.network(photoUrl!, fit: BoxFit.cover)
                          : const Center(child: Icon(Icons.storefront_rounded, size: 64, color: _subtitle)),
                    ),
                  ),
                  // Gradient overlay to make back button visible
                  Positioned(
                    top: 0, left: 0, right: 0, height: 100,
                    child: Container(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter, end: Alignment.bottomCenter,
                          colors: [Colors.black.withOpacity(0.4), Colors.transparent],
                        ),
                      ),
                    ),
                  ),
                  // Overlapping Info Card
                  Positioned(
                    bottom: 0, left: 24, right: 24,
                    child: Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(24),
                        boxShadow: [
                          BoxShadow(color: Colors.black.withOpacity(0.06), blurRadius: 24, offset: const Offset(0, 8)),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: _tertiary.withOpacity(0.15),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: const Text('PREMIUM PICK', 
                              style: TextStyle(color: Color(0xFF4A5C39), fontSize: 10, fontWeight: FontWeight.bold, letterSpacing: 0.5)),
                          ),
                          const SizedBox(height: 8),
                          Text(outletName, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: _heading, letterSpacing: -0.5)),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              const Icon(Icons.star_rounded, color: _primary, size: 16),
                              const SizedBox(width: 4),
                              const Text('4.8 (120+)', style: TextStyle(color: _subtitle, fontSize: 13, fontWeight: FontWeight.w600)),
                              const SizedBox(width: 16),
                              const Icon(Icons.access_time_rounded, color: _subtitle, size: 14),
                              const SizedBox(width: 4),
                              Text('~$prepTime mins', style: const TextStyle(color: _subtitle, fontSize: 13, fontWeight: FontWeight.w600)),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          const SliverToBoxAdapter(child: SizedBox(height: 24)),

          // 2. Slot Picker Section (Kept intact, beautifully styled)
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 8.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Pickup Slot', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: _heading)),
                  const SizedBox(height: 12),
                  slotsAsync.when(
                    data: (slots) => slots.isEmpty
                        ? Container(
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(color: Colors.red.shade50, borderRadius: BorderRadius.circular(12)),
                            child: const Text('No slots available right now.', style: TextStyle(color: Colors.red, fontWeight: FontWeight.w500)),
                          )
                        : _SlotPicker(slots: slots),
                    loading: () => const Center(child: CircularProgressIndicator(color: _primary)),
                    error: (e, _) => Text('Error loading slots: $e', style: const TextStyle(color: Colors.red)),
                  ),
                ],
              ),
            ),
          ),

          const SliverToBoxAdapter(child: SizedBox(height: 16)),

          // 3. Menu Items List
          menuAsync.when(
            data: (menu) {
              if (menu.isEmpty) {
                return const SliverFillRemaining(
                  child: Center(child: Text('No menu items available.', style: TextStyle(color: _subtitle))),
                );
              }
              final groupedMenu = _groupMenuByCategory(menu);
              return SliverList(
                delegate: SliverChildBuilderDelegate(
                  (context, index) {
                    final category = groupedMenu.keys.elementAt(index);
                    final items = groupedMenu[category]!;
                    return Padding(
                      padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(category, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: _heading)),
                          const SizedBox(height: 16),
                          ...items.map((item) => Padding(
                                padding: const EdgeInsets.only(bottom: 16),
                                child: _buildMenuItem(item, ref),
                              )),
                        ],
                      ),
                    );
                  },
                  childCount: groupedMenu.length,
                ),
              );
            },
            loading: () => const SliverFillRemaining(child: Center(child: CircularProgressIndicator(color: _primary))),
            error: (e, _) => SliverFillRemaining(child: Center(child: Text('Error: $e'))),
          ),
          
          // Extra padding for the floating cart bar
          const SliverToBoxAdapter(child: SizedBox(height: 100)),
        ],
      ),

      // Cart Sticky Bar (Identical to Home Screen)
      floatingActionButton: Consumer(
        builder: (context, ref, _) {
          final cart = ref.watch(cartProvider);
          if (cart.isEmpty) return const SizedBox.shrink();
          final total = ref.read(cartProvider.notifier).total;
          final count = cart.fold(0, (s, c) => s + c.quantity);
          return Container(
            margin: const EdgeInsets.symmetric(horizontal: 24),
            width: double.infinity,
            child: FloatingActionButton.extended(
              onPressed: () => context.push('/student/cart'),
              backgroundColor: _primary,
              elevation: 8,
              shadowColor: _primary.withOpacity(0.4),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              label: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(color: _heading.withOpacity(0.1), shape: BoxShape.circle),
                        child: const Icon(Icons.shopping_bag_rounded, color: _heading, size: 18),
                      ),
                      const SizedBox(width: 12),
                      Text('$count items', style: const TextStyle(color: _heading, fontWeight: FontWeight.bold, fontSize: 14)),
                    ],
                  ),
                  Text('View Cart • ₹${total.toStringAsFixed(0)}', style: const TextStyle(color: _heading, fontWeight: FontWeight.w800, fontSize: 14)),
                ],
              ),
            ),
          );
        },
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
    );
  }

  Widget _buildMenuItem(MenuItemModel item, WidgetRef ref) {
    final cart = ref.watch(cartProvider);
    final cartItem = cart.where((c) => c.menuItem.id == item.id).firstOrNull;
    final quantity = cartItem?.quantity ?? 0;
    final isAvailable = item.isAvailable;

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 16, offset: const Offset(0, 4))],
      ),
      padding: const EdgeInsets.all(12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          // Item Image
          ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: Container(
              width: 80, height: 80,
              color: _neutral.withOpacity(0.2),
              child: item.photoUrl != null
                  ? Image.network(item.photoUrl!, fit: BoxFit.cover)
                  : const Icon(Icons.fastfood_rounded, color: _subtitle, size: 32),
            ),
          ),
          const SizedBox(width: 16),
          
          // Details
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(item.name, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: _heading)),
                const SizedBox(height: 4),
                if (item.description != null)
                  Text(item.description!, maxLines: 2, overflow: TextOverflow.ellipsis, 
                    style: const TextStyle(color: _subtitle, fontSize: 12, height: 1.4)),
                const SizedBox(height: 8),
                Text('₹${item.price.toStringAsFixed(0)}', style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: _heading)),
              ],
            ),
          ),
          const SizedBox(width: 12),

          // Quantity Controls (Styled like the mockup)
          if (!isAvailable)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(color: Colors.grey.shade100, borderRadius: BorderRadius.circular(8)),
              child: const Text('Sold Out', style: TextStyle(color: Colors.grey, fontSize: 12, fontWeight: FontWeight.bold)),
            )
          else if (quantity == 0)
            InkWell(
              onTap: () => ref.read(cartProvider.notifier).addItem(item),
              borderRadius: BorderRadius.circular(12),
              child: Container(
                width: 40, height: 40,
                decoration: BoxDecoration(color: _primary.withOpacity(0.2), borderRadius: BorderRadius.circular(12)),
                child: const Icon(Icons.add, color: _primaryHighlight, size: 20),
              ),
            )
          else
            Container(
              height: 40,
              decoration: BoxDecoration(
                color: _bgSurface,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.grey.shade200),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    icon: const Icon(Icons.remove, size: 16, color: _heading),
                    onPressed: () => ref.read(cartProvider.notifier).removeItem(item.id),
                    padding: EdgeInsets.zero, constraints: const BoxConstraints(minWidth: 32),
                  ),
                  Text('$quantity', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: _heading)),
                  IconButton(
                    icon: const Icon(Icons.add, size: 16, color: _heading),
                    onPressed: () => ref.read(cartProvider.notifier).addItem(item),
                    padding: EdgeInsets.zero, constraints: const BoxConstraints(minWidth: 32),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _SlotPicker extends ConsumerWidget {
  final List<PickupSlot> slots;
  const _SlotPicker({required this.slots});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selectedSlot = ref.watch(selectedSlotProvider);

    return SizedBox(
      height: 44, // Taller for the pill look
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        itemCount: slots.length,
        itemBuilder: (context, index) {
          final slot = slots[index];
          final isSelected = selectedSlot?.id == slot.id;

          return Padding(
            padding: const EdgeInsets.only(right: 12),
            child: ChoiceChip(
              label: Text(slot.timeFormatted),
              selected: isSelected,
              onSelected: (selected) {
                if (selected) {
                  ref.read(selectedSlotProvider.notifier).state = slot;
                }
              },
              // Styling exactly like the mockup horizontal pills
              selectedColor: _primary,
              backgroundColor: _neutral.withOpacity(0.3),
              labelStyle: TextStyle(
                color: isSelected ? _heading : _subtitle,
                fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                fontSize: 13,
              ),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(24),
                side: BorderSide.none,
              ),
              showCheckmark: false,
              elevation: isSelected ? 4 : 0,
              shadowColor: _primary.withOpacity(0.4),
            ),
          );
        },
      ),
    );
  }
}