class BookingItem {
  final int? id;
  final int? bookingId;
  final String movieId;
  final String movieName;
  final double unitPrice;
  final int quantity;

  const BookingItem({
    this.id,
    this.bookingId,
    required this.movieId,
    required this.movieName,
    required this.unitPrice,
    required this.quantity,
  });

  double get lineTotal => unitPrice * quantity;

  Map<String, Object?> toMap() {
    final Map<String, Object?> data = <String, Object?>{
      'movie_id': movieId,
      'movie_name': movieName,
      'unit_price': unitPrice,
      'quantity': quantity,
    };
    if (id != null) {
      data['id'] = id;
    }
    if (bookingId != null) {
      data['booking_id'] = bookingId;
    }
    return data;
  }

  factory BookingItem.fromMap(Map<String, Object?> map) {
    final String movieId = map['movie_id'] as String;
    final String movieName = map['movie_name'] as String;
    final num priceNumber = map['unit_price'] as num;
    final double unitPrice = priceNumber.toDouble();
    final int quantity = map['quantity'] as int;

    return BookingItem(
      id: map['id'] as int?,
      bookingId: map['booking_id'] as int?,
      movieId: movieId,
      movieName: movieName,
      unitPrice: unitPrice,
      quantity: quantity,
    );
  }
}
