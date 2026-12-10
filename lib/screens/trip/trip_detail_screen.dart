import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../models/trip.dart';
import '../../state/trip_store.dart';
import '../../utils/format.dart';
import '../../services/deal_links.dart';
import '../deals_screen.dart';
import '../trips_screen.dart';
import 'balances_tab.dart';
import 'budget_tab.dart';
import 'expense_sheet.dart';
import 'expenses_tab.dart';
import 'itinerary_sheet.dart';
import 'itinerary_tab.dart';
import 'packing_tab.dart';
import 'trip_form_screen.dart';

class TripDetailScreen extends StatefulWidget {
  const TripDetailScreen({
    super.key,
    required this.tripId,
    this.initialTab = 0,
  });

  final String tripId;
  final int initialTab;

  @override
  State<TripDetailScreen> createState() => _TripDetailScreenState();
}

class _TripDetailScreenState extends State<TripDetailScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabs = TabController(
    length: 5,
    vsync: this,
    initialIndex: widget.initialTab,
  )..addListener(() => setState(() {}));

  static const _tabItems = [
    (Icons.map_outlined, 'Plan'),
    (Icons.receipt_long_outlined, 'Expenses'),
    (Icons.handshake_outlined, 'Balances'),
    (Icons.pie_chart_outline, 'Budget'),
    (Icons.backpack_outlined, 'Packing'),
  ];

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  Future<void> _onMenu(String action, Trip trip) async {
    final store = context.read<TripStore>();
    final messenger = ScaffoldMessenger.of(context);
    switch (action) {
      case 'edit':
        await Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => TripFormScreen(trip: trip),
            fullscreenDialog: true,
          ),
        );
      case 'deals':
        final now = DateTime.now();
        final today = DateTime(now.year, now.month, now.day);
        await Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => DealsScreen(
              showBack: true,
              initial: DealQuery(
                fromCity: '',
                toCity: trip.destination.split(',').first.trim(),
                depart: trip.startDate.isBefore(today) ? today : trip.startDate,
                returnDate: trip.endDate.isBefore(today) ? null : trip.endDate,
                travellers: trip.travellers.length,
              ),
            ),
          ),
        );
      case 'share':
        await Clipboard.setData(ClipboardData(text: tripSummary(trip)));
        messenger.showSnackBar(
          const SnackBar(
            content: Text('Trip summary copied – paste it in any chat'),
          ),
        );
      case 'delete':
        Navigator.of(context).pop();
        await store.deleteTrip(trip.id);
        messenger.showSnackBar(
          SnackBar(
            content: Text('Deleted "${trip.name}"'),
            action: SnackBarAction(
              label: 'Undo',
              onPressed: () => store.restoreTrip(trip),
            ),
          ),
        );
    }
  }

  Widget? _fab(Trip trip) {
    switch (_tabs.index) {
      case 0:
        return FloatingActionButton.extended(
          heroTag: 'fab-plan',
          onPressed: () => showItinerarySheet(context, trip),
          icon: const Icon(Icons.add_location_alt_outlined),
          label: const Text('Add to plan'),
        );
      case 1:
      case 2:
      case 3:
        return FloatingActionButton.extended(
          heroTag: 'fab-expense',
          onPressed: () => showExpenseSheet(context, trip),
          icon: const Icon(Icons.add_card),
          label: const Text('Add expense'),
        );
      default:
        return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<TripStore>();
    final trip = store.tripById(widget.tripId);
    if (trip == null) {
      return const Scaffold(
        body: Center(child: Text('This trip no longer exists')),
      );
    }
    final color = Color(trip.colorValue);
    final onColor = Colors.white;

    return Scaffold(
      floatingActionButton: _fab(trip),
      body: NestedScrollView(
        headerSliverBuilder: (context, _) => [
          SliverAppBar(
            pinned: true,
            expandedHeight: 190,
            backgroundColor: color,
            foregroundColor: onColor,
            iconTheme: IconThemeData(color: onColor),
            actions: [
              PopupMenuButton<String>(
                onSelected: (a) => _onMenu(a, trip),
                itemBuilder: (_) => const [
                  PopupMenuItem(
                    value: 'deals',
                    child: ListTile(
                      leading: Icon(Icons.local_offer_outlined),
                      title: Text('Find deals'),
                    ),
                  ),
                  PopupMenuItem(
                    value: 'edit',
                    child: ListTile(
                      leading: Icon(Icons.edit),
                      title: Text('Edit trip'),
                    ),
                  ),
                  PopupMenuItem(
                    value: 'share',
                    child: ListTile(
                      leading: Icon(Icons.ios_share),
                      title: Text('Copy summary'),
                    ),
                  ),
                  PopupMenuItem(
                    value: 'delete',
                    child: ListTile(
                      leading: Icon(Icons.delete_outline),
                      title: Text('Delete trip'),
                    ),
                  ),
                ],
              ),
            ],
            flexibleSpace: FlexibleSpaceBar(
              titlePadding: const EdgeInsetsDirectional.only(
                start: 56,
                bottom: 64,
                end: 56,
              ),
              title: Text(
                trip.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(color: onColor, fontWeight: FontWeight.w800),
              ),
              background: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [color, Color.lerp(color, Colors.black, 0.3)!],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                ),
                padding: const EdgeInsets.fromLTRB(56, 0, 20, 100),
                alignment: Alignment.bottomLeft,
                child: SafeArea(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Expanded(
                        child: Text(
                          '${trip.destination}  •  ${formatDateRange(trip.startDate, trip.endDate)}',
                          style: const TextStyle(color: Colors.white70),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      Text(trip.emoji, style: const TextStyle(fontSize: 40)),
                    ],
                  ),
                ),
              ),
            ),
            bottom: TabBar(
              controller: _tabs,
              isScrollable: true,
              tabAlignment: TabAlignment.start,
              labelColor: onColor,
              unselectedLabelColor: Colors.white70,
              indicatorColor: onColor,
              dividerColor: Colors.transparent,
              tabs: [
                for (final t in _tabItems)
                  Tab(icon: Icon(t.$1, size: 20), text: t.$2, height: 56),
              ],
            ),
          ),
        ],
        body: TabBarView(
          controller: _tabs,
          children: [
            for (final tab in [
              ItineraryTab(trip: trip),
              ExpensesTab(trip: trip),
              BalancesTab(trip: trip),
              BudgetTab(trip: trip),
              PackingTab(trip: trip),
            ])
              Align(
                alignment: Alignment.topCenter,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 840),
                  child: tab,
                ),
              ),
          ],
        ),
      ),
    );
  }
}
