import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'api.dart';

void main() => runApp(const App());

const Map<String, Map<String, String>> tr = {
  'en': {
    'title': 'Syria Hotels',
    'search': 'Search',
    'mybooking': 'My booking',
    'city': 'City',
    'any': 'Any',
    'maxprice': 'Max price per night',
    'minrating': 'Min rating',
    'dates': 'Choose dates',
    'sortprice': 'Sort by price',
    'sortrating': 'Sort by rating',
    'go': 'Search hotels',
    'none': 'No hotels found. The catalog is filled by hotel staff.',
    'night': '/ night',
    'free': 'free rooms',
    'book': 'Book',
    'guest': 'Guest name',
    'rooms': 'Rooms',
    'needdates': 'Choose check-in and check-out dates first.',
    'confirm': 'Confirm booking',
    'cancel': 'Cancel',
    'code': 'Booking code',
    'lookup': 'Look up',
    'cancelbk': 'Cancel booking',
    'map': 'Open map',
    'booked': 'Booked',
    'total': 'Total',
    'status': 'Status',
    'waking': 'The service may take up to a minute to wake up.',
  },
  'ar': {
    'title': 'فنادق سوريا',
    'search': 'بحث',
    'mybooking': 'حجزي',
    'city': 'المدينة',
    'any': 'الكل',
    'maxprice': 'أعلى سعر لليلة',
    'minrating': 'أقل تقييم',
    'dates': 'اختر التواريخ',
    'sortprice': 'ترتيب حسب السعر',
    'sortrating': 'ترتيب حسب التقييم',
    'go': 'ابحث عن فنادق',
    'none': 'لا توجد فنادق. يضيف موظفو الفنادق الكتالوج.',
    'night': '/ ليلة',
    'free': 'غرف متاحة',
    'book': 'احجز',
    'guest': 'اسم النزيل',
    'rooms': 'عدد الغرف',
    'needdates': 'اختر تاريخ الوصول والمغادرة أولاً.',
    'confirm': 'تأكيد الحجز',
    'cancel': 'إلغاء',
    'code': 'رمز الحجز',
    'lookup': 'استعلام',
    'cancelbk': 'إلغاء الحجز',
    'map': 'افتح الخريطة',
    'booked': 'تم الحجز',
    'total': 'الإجمالي',
    'status': 'الحالة',
    'waking': 'قد تستغرق الخدمة حتى دقيقة لتبدأ.',
  },
};

class App extends StatefulWidget {
  const App({super.key});
  @override
  State<App> createState() => _AppState();
}

class _AppState extends State<App> {
  String lang = 'ar';
  @override
  Widget build(BuildContext context) {
    String t(String k) => tr[lang]![k]!;
    return MaterialApp(
      title: 'Syria Hotels',
      theme: ThemeData(colorSchemeSeed: const Color(0xFF0B6E4F), useMaterial3: true),
      builder: (c, child) => Directionality(
        textDirection: lang == 'ar' ? TextDirection.rtl : TextDirection.ltr,
        child: child!,
      ),
      home: Home(
        lang: lang,
        t: t,
        onLang: () => setState(() => lang = lang == 'ar' ? 'en' : 'ar'),
      ),
    );
  }
}

class Home extends StatefulWidget {
  final String lang;
  final String Function(String) t;
  final VoidCallback onLang;
  const Home({super.key, required this.lang, required this.t, required this.onLang});
  @override
  State<Home> createState() => _HomeState();
}

String fmt(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

class _HomeState extends State<Home> {
  int tab = 0;
  @override
  Widget build(BuildContext context) {
    final t = widget.t;
    return Scaffold(
      appBar: AppBar(
        title: Text(t('title')),
        actions: [
          TextButton(
            onPressed: widget.onLang,
            child: Text(widget.lang == 'ar' ? 'EN' : 'عربي'),
          ),
        ],
      ),
      body: tab == 0 ? SearchTab(lang: widget.lang, t: t) : BookingTab(t: t),
      bottomNavigationBar: NavigationBar(
        selectedIndex: tab,
        onDestinationSelected: (i) => setState(() => tab = i),
        destinations: [
          NavigationDestination(icon: const Icon(Icons.search), label: t('search')),
          NavigationDestination(icon: const Icon(Icons.confirmation_number), label: t('mybooking')),
        ],
      ),
    );
  }
}

class SearchTab extends StatefulWidget {
  final String lang;
  final String Function(String) t;
  const SearchTab({super.key, required this.lang, required this.t});
  @override
  State<SearchTab> createState() => _SearchTabState();
}

class _SearchTabState extends State<SearchTab> {
  List<String> cities = [];
  String? city;
  final maxPrice = TextEditingController();
  double minRating = 0;
  DateTimeRange? range;
  String sort = 'price';
  List<Hotel>? results;
  bool loading = false;
  String? error;

  @override
  void initState() {
    super.initState();
    fetchCities().then((c) {
      if (mounted) setState(() => cities = c);
    }).catchError((_) {});
  }

  Future<void> run() async {
    setState(() {
      loading = true;
      error = null;
    });
    try {
      final r = await searchHotels(
        city: city,
        maxPrice: double.tryParse(maxPrice.text),
        minRating: minRating,
        checkIn: range == null ? null : fmt(range!.start),
        checkOut: range == null ? null : fmt(range!.end),
        sort: sort,
      );
      setState(() => results = r);
    } catch (e) {
      setState(() => error = e.toString());
    } finally {
      setState(() => loading = false);
    }
  }

  Future<void> pickDates() async {
    final now = DateTime.now();
    final r = await showDateRangePicker(
      context: context,
      firstDate: DateTime(now.year, now.month, now.day),
      lastDate: now.add(const Duration(days: 365)),
    );
    if (r != null) setState(() => range = r);
  }

  void openBook(Hotel h) {
    final t = widget.t;
    if (range == null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(t('needdates'))));
      return;
    }
    final guest = TextEditingController();
    int rooms = 1;
    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setD) => AlertDialog(
          title: Text(widget.lang == 'ar' && h.nameAr.isNotEmpty ? h.nameAr : h.name),
          content: Column(mainAxisSize: MainAxisSize.min, children: [
            Text('${fmt(range!.start)}  →  ${fmt(range!.end)}'),
            TextField(controller: guest, decoration: InputDecoration(labelText: t('guest'))),
            Row(children: [
              Text(t('rooms')),
              IconButton(onPressed: rooms > 1 ? () => setD(() => rooms--) : null, icon: const Icon(Icons.remove)),
              Text('$rooms'),
              IconButton(onPressed: rooms < 20 ? () => setD(() => rooms++) : null, icon: const Icon(Icons.add)),
            ]),
          ]),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: Text(t('cancel'))),
            FilledButton(
              onPressed: () async {
                final nav = Navigator.of(ctx);
                final msg = ScaffoldMessenger.of(context);
                try {
                  final b = await book(
                    hotelId: h.id,
                    guest: guest.text.trim(),
                    checkIn: fmt(range!.start),
                    checkOut: fmt(range!.end),
                    rooms: rooms,
                  );
                  nav.pop();
                  msg.showSnackBar(SnackBar(
                    content: Text('${t('booked')}: ${b['code']}  ${t('total')}: ${b['total']}'),
                    duration: const Duration(seconds: 12),
                  ));
                } catch (e) {
                  msg.showSnackBar(SnackBar(content: Text(e.toString())));
                }
              },
              child: Text(t('confirm')),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = widget.t;
    return ListView(padding: const EdgeInsets.all(12), children: [
      DropdownButtonFormField<String?>(
        value: city,
        decoration: InputDecoration(labelText: t('city')),
        items: [
          DropdownMenuItem<String?>(value: null, child: Text(t('any'))),
          ...cities.map((c) => DropdownMenuItem<String?>(value: c, child: Text(c))),
        ],
        onChanged: (v) => setState(() => city = v),
      ),
      TextField(
        controller: maxPrice,
        keyboardType: TextInputType.number,
        decoration: InputDecoration(labelText: t('maxprice')),
      ),
      Row(children: [
        Text('${t('minrating')}: ${minRating.toStringAsFixed(1)}'),
        Expanded(
          child: Slider(
            value: minRating,
            min: 0,
            max: 5,
            divisions: 10,
            onChanged: (v) => setState(() => minRating = v),
          ),
        ),
      ]),
      OutlinedButton.icon(
        onPressed: pickDates,
        icon: const Icon(Icons.date_range),
        label: Text(range == null ? t('dates') : '${fmt(range!.start)} → ${fmt(range!.end)}'),
      ),
      SegmentedButton<String>(
        segments: [
          ButtonSegment(value: 'price', label: Text(t('sortprice'))),
          ButtonSegment(value: 'rating', label: Text(t('sortrating'))),
        ],
        selected: {sort},
        onSelectionChanged: (s) => setState(() => sort = s.first),
      ),
      const SizedBox(height: 8),
      FilledButton(onPressed: loading ? null : run, child: Text(t('go'))),
      if (loading) ...[
        const SizedBox(height: 12),
        const LinearProgressIndicator(),
        Padding(padding: const EdgeInsets.all(8), child: Text(t('waking'))),
      ],
      if (error != null) Padding(padding: const EdgeInsets.all(8), child: Text(error!, style: const TextStyle(color: Colors.red))),
      if (results != null && results!.isEmpty) Padding(padding: const EdgeInsets.all(12), child: Text(t('none'))),
      ...?results?.map((h) => Card(
            child: ListTile(
              title: Text(widget.lang == 'ar' && h.nameAr.isNotEmpty ? h.nameAr : h.name),
              subtitle: Text(
                '${h.city}  ★ ${h.rating}  ${h.price} ${t('night')}'
                '${h.freeRooms != null ? '  (${h.freeRooms} ${t('free')})' : ''}',
              ),
              trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                if (h.map != null)
                  IconButton(
                    tooltip: t('map'),
                    icon: const Icon(Icons.map),
                    onPressed: () => launchUrl(Uri.parse(h.map!), mode: LaunchMode.externalApplication),
                  ),
                FilledButton(onPressed: () => openBook(h), child: Text(t('book'))),
              ]),
            ),
          )),
    ]);
  }
}

class BookingTab extends StatefulWidget {
  final String Function(String) t;
  const BookingTab({super.key, required this.t});
  @override
  State<BookingTab> createState() => _BookingTabState();
}

class _BookingTabState extends State<BookingTab> {
  final code = TextEditingController();
  Map<String, dynamic>? info;
  String? error;

  Future<void> act(Future<Map<String, dynamic>> Function(String) f, {bool reload = false}) async {
    setState(() => error = null);
    try {
      final r = await f(code.text);
      if (reload) {
        final r2 = await lookup(code.text);
        setState(() => info = r2);
      } else {
        setState(() => info = r);
      }
    } catch (e) {
      setState(() {
        error = e.toString();
        if (!reload) info = null;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = widget.t;
    return ListView(padding: const EdgeInsets.all(12), children: [
      TextField(controller: code, decoration: InputDecoration(labelText: t('code'))),
      const SizedBox(height: 8),
      Row(children: [
        FilledButton(onPressed: () => act(lookup), child: Text(t('lookup'))),
        const SizedBox(width: 8),
        OutlinedButton(onPressed: () => act(cancelBooking, reload: true), child: Text(t('cancelbk'))),
      ]),
      if (error != null) Padding(padding: const EdgeInsets.all(8), child: Text(error!, style: const TextStyle(color: Colors.red))),
      if (info != null)
        Card(
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Text(info!.entries.map((e) => '${e.key}: ${e.value}').join('\n')),
          ),
        ),
    ]);
  }
}
