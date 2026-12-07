import 'package:flutter/material.dart';

/// Category metadata shared by expenses, activity and insights.
class CategoryMeta {
  const CategoryMeta({
    required this.id,
    required this.label,
    required this.icon,
    required this.color,
  });

  final String id;
  final String label;
  final IconData icon;
  final Color color;
}

const categories = <String, CategoryMeta>{
  'food': CategoryMeta(
    id: 'food',
    label: 'Food & drinks',
    icon: Icons.restaurant_rounded,
    color: Color(0xFF35D6B0),
  ),
  'stay': CategoryMeta(
    id: 'stay',
    label: 'Stay',
    icon: Icons.bed_rounded,
    color: Color(0xFFE3E8EF),
  ),
  'transport': CategoryMeta(
    id: 'transport',
    label: 'Transport',
    icon: Icons.directions_car_rounded,
    color: Color(0xFFB4C0CF),
  ),
  'activities': CategoryMeta(
    id: 'activities',
    label: 'Activities',
    icon: Icons.surfing_rounded,
    color: Color(0xFF8494AA),
  ),
  'groceries': CategoryMeta(
    id: 'groceries',
    label: 'Groceries',
    icon: Icons.shopping_basket_rounded,
    color: Color(0xFF5F6E84),
  ),
  'shopping': CategoryMeta(
    id: 'shopping',
    label: 'Shopping',
    icon: Icons.shopping_bag_rounded,
    color: Color(0xFF42506A),
  ),
  'rent': CategoryMeta(
    id: 'rent',
    label: 'Rent',
    icon: Icons.home_work_rounded,
    color: Color(0xFF2C3849),
  ),
  'utilities': CategoryMeta(
    id: 'utilities',
    label: 'Utilities',
    icon: Icons.bolt_rounded,
    color: Color(0xFF1D2735),
  ),
  'household': CategoryMeta(
    id: 'household',
    label: 'Household',
    icon: Icons.cleaning_services_rounded,
    color: Color(0xFFB4C0CF),
  ),
  'entertainment': CategoryMeta(
    id: 'entertainment',
    label: 'Entertainment',
    icon: Icons.movie_rounded,
    color: Color(0xFF8494AA),
  ),
  'health': CategoryMeta(
    id: 'health',
    label: 'Health',
    icon: Icons.favorite_rounded,
    color: Color(0xFF5F6E84),
  ),
  'other': CategoryMeta(
    id: 'other',
    label: 'Other',
    icon: Icons.receipt_long_rounded,
    color: Color(0xFF2C3849),
  ),
};

CategoryMeta categoryOf(String id) => categories[id] ?? categories['other']!;

const tripEmojis = <String>[
  '✈️',
  '🏝️',
  '🏔️',
  '🚗',
  '🏡',
  '🥂',
  '🍜',
  '🎉',
  '⛺',
  '🚂',
  '🏖️',
  '🎿',
  '🌮',
  '🎸',
  '🌿',
  '💼',
  '🚴',
  '🐾',
  '🏕️',
  '🍕',
];
