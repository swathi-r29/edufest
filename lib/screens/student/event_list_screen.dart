// ============================================================
// SCREEN: EventListScreen
// ROLE  : Student
// Filters: Category | Club | Date range | Sort | Search
// ============================================================
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../providers/event_provider.dart';
import '../../widgets/event_card.dart';
import '../../widgets/category_chip.dart';
import '../../widgets/shimmer_loader.dart';
import '../../utils/constants.dart';
import '../../utils/theme.dart';

class EventListScreen extends StatefulWidget {
  const EventListScreen({super.key});

  @override State<EventListScreen> createState() => _EventListScreenState();
}

class _EventListScreenState extends State<EventListScreen> {
  final _searchCtrl = TextEditingController();
  bool  _showFilters = false;

  @override
  void dispose() { _searchCtrl.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    final prov = context.watch<EventProvider>();

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: SafeArea(
        child: Column(children: [
          // ── Header ──
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
            child: Column(children: [
              Row(children: [
              Expanded(child: Text('Explore Events',
                  style: TextStyle(
                      fontSize: 20, fontWeight: FontWeight.w900,
                      letterSpacing: -0.5,
                      color: Theme.of(context).textTheme.headlineMedium?.color))),
                IconButton(
                  icon: Icon(Icons.filter_list_rounded,
                    color: _showFilters
                        ? AppColors.primary : AppColors.textMuted),
                  tooltip: 'Filters',
                  onPressed: () =>
                      setState(() => _showFilters = !_showFilters)),
              ]),
              const SizedBox(height: 10),

              // Search
              TextField(
                controller: _searchCtrl,
                onChanged: prov.search,
                decoration: InputDecoration(
                  hintText: 'Search by title, club, venue...',
                  prefixIcon: const Icon(Icons.search_rounded,
                      color: AppColors.textDim),
                  suffixIcon: _searchCtrl.text.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.clear, color: AppColors.textDim),
                          onPressed: () {
                            _searchCtrl.clear(); prov.search('');
                          })
                      : null)),
              const SizedBox(height: 10),

              // Category chips (always visible)
              SizedBox(
                height: 38,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  separatorBuilder: (_, __) => const SizedBox(width: 8),
                  itemCount: AppConstants.categories.length,
                  itemBuilder: (_, i) {
                    final c = AppConstants.categories[i];
                    return CategoryChip(
                      label: c['label']!, icon: c['icon']!,
                      isSelected: prov.selectedCategory == c['key'],
                      onTap: () => prov.selectCategory(c['key']!));
                  },
                ),
              ),

              // Expanded filters
              AnimatedContainer(
                duration: const Duration(milliseconds: 250),
                curve: Curves.easeInOut,
                height: _showFilters ? 130 : 0,
                child: SingleChildScrollView(
                  physics: const NeverScrollableScrollPhysics(),
                  child: Column(children: [
                    const SizedBox(height: 10),

                    // Club filter
                    Row(children: [
                      const Text('Club: ',
                          style: TextStyle(
                              fontSize: 11,
                              color: AppColors.textMuted,
                              fontWeight: FontWeight.w700)),
                      Expanded(
                        child: SizedBox(
                          height: 32,
                          child: ListView(
                            scrollDirection: Axis.horizontal,
                            children: prov.clubs.take(8).map((club) {
                              return GestureDetector(
                                onTap: () => prov.selectClub(club),
                                child: AnimatedContainer(
                                  duration: const Duration(milliseconds: 180),
                                  margin: const EdgeInsets.only(right: 6),
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 10, vertical: 5),
                                  decoration: BoxDecoration(
                                    color: prov.selectedClub == club
                                        ? AppColors.accent.withOpacity(0.15)
                                        : Theme.of(context).colorScheme.surface,
                                    borderRadius: BorderRadius.circular(8),
                                    border: Border.all(
                                      color: prov.selectedClub == club
                                          ? AppColors.accent.withOpacity(0.5)
                                          : Theme.of(context).dividerColor.withOpacity(0.1),
                                    ),
                                  ),
                                  child: Text(
                                    club == 'all' ? '🏛 All Clubs' : club,
                                    style: TextStyle(
                                      fontSize: 10,
                                      fontWeight: FontWeight.w700,
                                      color: prov.selectedClub == club
                                          ? AppColors.accent
                                          : AppColors.textMuted,
                                    ),
                                  ),
                                ),
                              );
                            }).toList(), // ✅ FIXED
                          ),
                        ),
                      ),
                    ]),
                    const SizedBox(height: 10),

                    // Sort
                    Row(children: [
                      const Text('Sort: ',
                        style: TextStyle(
                            fontSize: 11, color: AppColors.textMuted,
                            fontWeight: FontWeight.w700)),
                      ...[
                        ['date', '📅 Date'],
                        ['popularity', '🔥 Popular'],
                        ['fee', '💰 Fee'],
                      ].map((s) => GestureDetector(
                        onTap: () => prov.setSort(s[0]),
                        child: Container(
                          margin: const EdgeInsets.only(right: 6),
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 5),
                          decoration: BoxDecoration(
                            color: Theme.of(context).colorScheme.surface,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: Theme.of(context).dividerColor.withOpacity(0.1))),
                          child: Text(s[1],
                            style: TextStyle(
                                fontSize: 10, fontWeight: FontWeight.w700,
                                color: Theme.of(context).textTheme.bodySmall?.color))))),
                    ]),
                  ]),
                ),
              ),
            ]),
          ),
          const SizedBox(height: 6),

          // ── Results count ──
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
            child: Row(children: [
              Text('${prov.events.length} events',
                style: TextStyle(
                    fontSize: 11, color: Theme.of(context).textTheme.bodySmall?.color,
                    fontWeight: FontWeight.w600)),
              const Spacer(),
              if (prov.selectedCategory != 'all' ||
                  prov.selectedClub != 'all')
                GestureDetector(
                  onTap: () {
                    prov.selectCategory('all');
                    prov.selectClub('all');
                    _searchCtrl.clear();
                    prov.search('');
                  },
                  child: const Text('Clear all filters',
                    style: TextStyle(
                        fontSize: 11, color: AppColors.primary,
                        fontWeight: FontWeight.w700))),
            ]),
          ),

          // ── Event List ──
          Expanded(
            child: prov.isLoading
                ? ListView.builder(
                    itemCount: 5,
                    itemBuilder: (_, __) => const EventCardShimmer())
                : prov.events.isEmpty
                    ? Center(child: Column(
                        mainAxisSize: MainAxisSize.min, children: [
                        const Text('🔍',
                            style: TextStyle(fontSize: 48)),
                        const SizedBox(height: 12),
                        const Text('No events found',
                          style: TextStyle(
                              color: AppColors.textMuted, fontSize: 16,
                              fontWeight: FontWeight.w700)),
                        const SizedBox(height: 6),
                        TextButton(
                          onPressed: () {
                            prov.selectCategory('all');
                            prov.selectClub('all');
                            _searchCtrl.clear();
                            prov.search('');
                          },
                          child: const Text('Clear all filters')),
                      ]))
                    : ListView.builder(
                        itemCount: prov.events.length,
                        itemBuilder: (_, i) => EventCard(
                          event: prov.events[i],
                          onTap: () => context.push(
                            '/student/event/${prov.events[i].id}'))),
          ),
        ]),
      ),
    );
  }
}
