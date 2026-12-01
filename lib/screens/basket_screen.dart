import 'package:flutter/material.dart';
import 'package:southsea_cinema/constants.dart';
import 'package:southsea_cinema/database/cinema_db.dart';
import 'package:southsea_cinema/models/basket_item.dart';
import 'package:southsea_cinema/models/booking.dart';
import 'package:southsea_cinema/models/booking_item.dart';
import 'package:southsea_cinema/repositories/basket_repository.dart';
import 'package:southsea_cinema/widgets/nav_drawer.dart';
import 'package:southsea_cinema/widgets/primary_button.dart';

class BasketScreen extends StatefulWidget {
  const BasketScreen({super.key});

  @override
  State<BasketScreen> createState() {
    return _BasketScreenState();
  }
}

class _BasketScreenState extends State<BasketScreen> {
  List<Booking> _bookings = [];
  Map<int, List<BookingItem>> _bookingItems = {};
  bool _loading = true;
  String _errorMessage = '';

  @override
  void initState() {
    super.initState();
    _loadBookings();
  }

  Future<void> _loadBookings() async {
    try {
      final List<Booking> bookings =
          await CinemaDatabase.instance.getAllBookings();
      final Map<int, List<BookingItem>> bookingItems = {};
      for (final Booking booking in bookings) {
        final int? bookingId = booking.id;
        if (bookingId != null) {
          bookingItems[bookingId] =
              await CinemaDatabase.instance.getItemsForBooking(bookingId);
        }
      }
      if (!mounted) {
        return;
      }
      setState(() {
        _bookings = bookings;
        _bookingItems = bookingItems;
        _loading = false;
      });
    } catch (error) {
      if (!mounted) {
        return;
      }
      setState(() {
        _errorMessage = 'Could not load bookings: $error';
        _loading = false;
      });
    }
  }

  String _buildSummary(List<BasketItem> items) {
    final List<String> parts = [];
    for (final BasketItem item in items) {
      parts.add('${item.quantity} x ${item.movie.name}');
    }
    return parts.join(', ');
  }

  String _formatDate(DateTime now) {
    final String day = now.day.toString().padLeft(2, '0');
    final String month = now.month.toString().padLeft(2, '0');
    final String hour = now.hour.toString().padLeft(2, '0');
    final String minute = now.minute.toString().padLeft(2, '0');
    return '$day/$month/${now.year} $hour:$minute';
  }

  Future<void> _checkout(
      BasketRepository basket, List<BasketItem> items) async {
    final String summary = _buildSummary(items);
    final double total = basket.getTotalDue() / 100;
    final String date = _formatDate(DateTime.now());

    final List<BookingItem> bookingItems = [];
    for (final BasketItem item in items) {
      bookingItems.add(BookingItem(
        movieId: item.movie.id,
        movieName: item.movie.name,
        unitPrice: item.movie.ticketPrice / 100,
        quantity: item.quantity,
      ));
    }

    try {
      final CinemaDatabase database = CinemaDatabase.instance;
      final int bookingNumber = await database.getNextBookingNumber();
      final Booking booking = Booking(
        bookingNumber: bookingNumber,
        summary: summary,
        total: total,
        date: date,
      );
      await database.saveBookingWithItems(booking, bookingItems);
      basket.clear();
      if (!mounted) {
        return;
      }
      setState(() {});
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('Booking $bookingNumber confirmed. '
              'Your tickets have been bought.')));
      await _loadBookings();
    } catch (error) {
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Unable to save the booking: $error')));
    }
  }

  Widget _buildBookingItemRow(BookingItem item) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2.0),
      child: Row(
        children: [
          Expanded(
            child: Text(
              '${item.quantity} x ${item.movieName} '
              '(£${item.unitPrice.toStringAsFixed(2)} each)',
            ),
          ),
          Text('£${item.lineTotal.toStringAsFixed(2)}'),
        ],
      ),
    );
  }

  Widget _buildBookingDetails(Booking booking) {
    List<BookingItem> items = [];
    final List<BookingItem>? savedItems = _bookingItems[booking.id];
    if (savedItems != null) {
      items = savedItems;
    }

    if (items.isEmpty) {
      return Text(booking.summary);
    }

    final List<Widget> rows = [];
    for (final BookingItem item in items) {
      rows.add(_buildBookingItemRow(item));
    }
    return Column(children: rows);
  }

  Widget _buildBookingCard(Booking booking) {
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 8.0),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Booking #${booking.bookingNumber}',
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  '£${booking.total.toStringAsFixed(2)}',
                ),
              ],
            ),
            const SizedBox(height: 4),
            _buildBookingDetails(booking),
            const SizedBox(height: 4),
            Text(
              booking.date,
              style: const TextStyle(fontSize: 12, color: cinemaFontMuted),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPastBookings() {
    final Widget body;
    if (_loading) {
      body = const Center(child: CircularProgressIndicator());
    } else if (_errorMessage.isNotEmpty) {
      body = Text(
        _errorMessage,
      );
    } else if (_bookings.isEmpty) {
      body = const Center(
        child: Padding(
          padding: EdgeInsets.symmetric(vertical: 32.0),
          child: Text(
            'No bookings yet',
            style: TextStyle(fontSize: 16, color: cinemaFontMuted),
          ),
        ),
      );
    } else {
      final List<Widget> cards = [];
      for (final Booking booking in _bookings) {
        cards.add(_buildBookingCard(booking));
      }
      body = Column(children: cards);
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('PREVIOUS BOOKINGS', style: cinemaSectionTitleStyle),
        const SizedBox(height: 16),
        body,
      ],
    );
  }

  Widget _buildEmptyState() {
    return const Center(
      child: Padding(
        padding: EdgeInsets.symmetric(vertical: 32.0),
        child: Text(
          'The basket is empty',
          style: TextStyle(fontSize: 16, color: cinemaFontMuted),
        ),
      ),
    );
  }

  TableRow _buildLineItem(BasketRepository basket, BasketItem item, int index) {
    return TableRow(
      children: [
        Text(
          '${item.quantity} tickets',
        ),
        Text(
          '${item.movie.name}\n'
          '${item.movie.screenings.join('\n')}\n'
          'Southsea Cinema Room',
        ),
        Text(
          '£${(item.lineTotal / 100).toStringAsFixed(2)}',
          textAlign: TextAlign.right,
        ),
        Align(
          alignment: Alignment.centerRight,
          child: IconButton(
            key: Key('delete_$index'),
            style: IconButton.styleFrom(
              backgroundColor: cinemaBrandDark,
              shape: const RoundedRectangleBorder(
                borderRadius: BorderRadius.zero,
              ),
            ),
            icon: const Icon(Icons.delete_outline, color: cinemaFontWhite),
            onPressed: () {
              setState(() {
                basket.removeItem(index);
              });
            },
          ),
        ),
      ],
    );
  }

  Widget _buildTotalRow(String label, String value, {bool bold = false}) {
    final TextStyle style;
    if (bold) {
      style = const TextStyle(
        fontWeight: FontWeight.bold,
        fontSize: 16,
      );
    } else {
      style = const TextStyle();
    }

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: style),
          Text(value, style: style),
        ],
      ),
    );
  }

  Widget _buildBasketList(BasketRepository basket, List<BasketItem> items) {
    const TextStyle headerStyle = TextStyle(
      fontWeight: FontWeight.bold,
    );

    final List<TableRow> rows = [];
    rows.add(
      const TableRow(
        children: [
          Text('Item', style: headerStyle),
          Text('Details', style: headerStyle),
          Text('Price', style: headerStyle, textAlign: TextAlign.right),
          SizedBox(),
        ],
      ),
    );

    for (int index = 0; index < items.length; index++) {
      final BasketItem item = items[index];
      rows.add(_buildLineItem(basket, item, index));
    }

    final List<Widget> children = [];

    children.add(const Text('MY ORDER', style: cinemaSectionTitleStyle));
    children.add(const SizedBox(height: 16));
    children.add(
      Table(
        defaultVerticalAlignment: TableCellVerticalAlignment.top,
        children: rows,
      ),
    );

    children.add(const SizedBox(height: 24));
    children.add(
      _buildTotalRow(
        'Service Charge',
        '£${(basket.getServiceCharge() / 100).toStringAsFixed(2)}',
      ),
    );
    children.add(
      _buildTotalRow(
        'Total Due',
        '£${(basket.getTotalDue() / 100).toStringAsFixed(2)}',
        bold: true,
      ),
    );
    children.add(const SizedBox(height: 24));

    children.add(
      SizedBox(
        width: double.infinity,
        child: PrimaryButton(
          label: 'BUY TICKETS',
          onPressed: () {
            _checkout(basket, items);
          },
        ),
      ),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: children,
    );
  }

  @override
  Widget build(BuildContext context) {
    final BasketRepository basket = BasketRepository.instance;
    final List<BasketItem> items = basket.getItems();

    final Widget content;
    if (items.isEmpty) {
      content = _buildEmptyState();
    } else {
      content = _buildBasketList(basket, items);
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text(appTitle),
      ),
      drawer: const NavDrawer(),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            content,
            const SizedBox(height: 32),
            _buildPastBookings(),
          ],
        ),
      ),
    );
  }
}
