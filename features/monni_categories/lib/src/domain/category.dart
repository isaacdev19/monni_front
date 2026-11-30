import 'package:core/core.dart';
import 'package:monni_categories/src/domain/category_icon.dart';

/// An expense or income category.
final class Category {
  /// Creates a category.
  const Category({
    required this.id,
    required this.name,
    required this.kind,
    required this.icon,
    required this.sortOrder,
    required this.isArchived,
    required this.isDeleted,
  });

  /// UUID of the category.
  final String id;

  /// Name shown to the user, already normalized (see `CategoryName`).
  final String name;

  /// Whether it groups expenses or incomes. It never changes.
  final EntryKind kind;

  /// Icon shown next to the name.
  final CategoryIcon icon;

  /// Position in lists of the same kind, ascending.
  final int sortOrder;

  /// Archived: kept for old transactions, not offered for new ones.
  final bool isArchived;

  /// Soft deleted: gone from every list. Only `findById` returns it.
  final bool isDeleted;

  @override
  bool operator ==(Object other) =>
      other is Category &&
      other.id == id &&
      other.name == name &&
      other.kind == kind &&
      other.icon == icon &&
      other.sortOrder == sortOrder &&
      other.isArchived == isArchived &&
      other.isDeleted == isDeleted;

  @override
  int get hashCode =>
      Object.hash(id, name, kind, icon, sortOrder, isArchived, isDeleted);

  @override
  String toString() =>
      'Category($name, ${kind.name}, ${icon.name}, order $sortOrder'
      '${isArchived ? ', archived' : ''}${isDeleted ? ', deleted' : ''})';
}
