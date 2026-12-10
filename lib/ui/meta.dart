// Labels, icons and colours for each kind of thing in a trip.

import 'package:material_ui/material_ui.dart';

import '../data/models.dart';

class Meta {
  const Meta(this.label, this.icon, this.color);
  final String label;
  final IconData icon;
  final Color color;
}

Meta activityMeta(ActivityKind k) => switch (k) {
      ActivityKind.sight => const Meta('Sightseeing', Icons.photo_camera_rounded, Color(0xFF7C4DFF)),
      ActivityKind.food => const Meta('Food & drink', Icons.restaurant_rounded, Color(0xFFFF7043)),
      ActivityKind.activity => const Meta('Activity', Icons.hiking_rounded, Color(0xFF00BFA5)),
      ActivityKind.transport => const Meta('Getting around', Icons.directions_car_rounded, Color(0xFF2979FF)),
      ActivityKind.shopping => const Meta('Shopping', Icons.shopping_bag_rounded, Color(0xFFEC407A)),
      ActivityKind.rest => const Meta('Rest', Icons.spa_rounded, Color(0xFF26A69A)),
      ActivityKind.note => const Meta('Note', Icons.sticky_note_2_rounded, Color(0xFF8D6E63)),
    };

Meta ticketMeta(TicketKind k) => switch (k) {
      TicketKind.flight => const Meta('Flight', Icons.flight_takeoff_rounded, Color(0xFF2979FF)),
      TicketKind.train => const Meta('Train', Icons.train_rounded, Color(0xFF00897B)),
      TicketKind.bus => const Meta('Bus', Icons.directions_bus_rounded, Color(0xFFF9A825)),
      TicketKind.ferry => const Meta('Ferry', Icons.directions_boat_rounded, Color(0xFF0288D1)),
      TicketKind.car => const Meta('Car / cab', Icons.local_taxi_rounded, Color(0xFF5D4037)),
      TicketKind.event => const Meta('Event / entry', Icons.confirmation_number_rounded, Color(0xFFD81B60)),
      TicketKind.other => const Meta('Other', Icons.receipt_long_rounded, Color(0xFF546E7A)),
    };

Meta categoryMeta(Category c) => switch (c) {
      Category.stay => const Meta('Stay', Icons.hotel_rounded, Color(0xFF7C4DFF)),
      Category.transport => const Meta('Transport', Icons.commute_rounded, Color(0xFF2979FF)),
      Category.food => const Meta('Food', Icons.restaurant_rounded, Color(0xFFFF7043)),
      Category.activities => const Meta('Activities', Icons.local_activity_rounded, Color(0xFF00BFA5)),
      Category.shopping => const Meta('Shopping', Icons.shopping_bag_rounded, Color(0xFFEC407A)),
      Category.other => const Meta('Other', Icons.more_horiz_rounded, Color(0xFF78909C)),
    };

const hotelColor = Color(0xFF7C4DFF);

const tripColors = <int>[
  0xFF3D5AFE, 0xFF00BFA5, 0xFFFF6D00, 0xFFD500F9, 0xFFFF1744,
  0xFF2962FF, 0xFF00C853, 0xFFFFAB00, 0xFF6200EA, 0xFF00B8D4,
];

const personColors = <int>[
  0xFFEF5350, 0xFF42A5F5, 0xFF66BB6A, 0xFFFFA726, 0xFFAB47BC,
  0xFF26C6DA, 0xFFEC407A, 0xFF8D6E63, 0xFF5C6BC0, 0xFF9CCC65,
];

const tripEmojis = ['✈️', '🏖️', '🏔️', '🏙️', '🏕️', '🚗', '🚆', '🛳️', '🗼', '🏝️', '🎒', '🌋', '🎡', '🕌', '🍜', '❄️'];

const currencies = ['₹', '\$', '€', '£', '¥', '฿', 'AED ', 'S\$', 'A\$', 'CHF '];

const checklistSuggestions = [
  'Passport / ID', 'Tickets printed or saved', 'Phone charger', 'Power bank',
  'Travel adapter', 'Medicines', 'Sunscreen', 'Toiletries', 'Cash & cards',
  'Travel insurance', 'Hotel confirmations', 'Comfortable shoes',
];
