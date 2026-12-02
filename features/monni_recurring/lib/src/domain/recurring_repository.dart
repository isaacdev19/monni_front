import 'package:core/core.dart';
import 'package:monni_recurring/src/domain/recurring_failure.dart';
import 'package:monni_recurring/src/domain/recurring_item.dart';
import 'package:monni_recurring/src/domain/recurring_rules.dart';

/// The fields a user enters for a fixed expense (Figma 51:1356), to create
/// or update it. Checked with [RecurringRules.check].
final class RecurringItemInput {
  /// Creates the input.
  const RecurringItemInput({
    required this.name,
    required this.amount,
    required this.categoryId,
    required this.dayOfMonth,
    required this.startMonth,
    this.endMonth,
  });

  /// Name as typed; saved normalized ([RecurringRules.normalizeName]).
  final String name;

  /// Usual amount.
  final Money amount;

  /// Expense category, not archived unless the item already had it.
  final String categoryId;

  /// Day of the month it is due, 1 to 31.
  final int dayOfMonth;

  /// First month it applies to.
  final YearMonth startMonth;

  /// Last month it applies to; null when it has no end.
  final YearMonth? endMonth;
}

/// Reads and writes fixed expense templates. Screens use it, never the
/// database.
///
/// Every list holds live (not deleted) expense items, by name (case and
/// accents do not matter) and then by id. Writes throw a
/// [RecurringFailure] when a rule rejects them. Payments are transactions:
/// nothing here changes them.
abstract interface class RecurringRepository {
  /// Every live item, active and paused.
  Stream<List<RecurringItem>> watchAll();

  /// Live items that are active.
  Stream<List<RecurringItem>> watchActive();

  /// Live items that apply to [month] ([RecurringItem.appliesTo]). The
  /// screen orders them with `RecurringMonth`.
  Stream<List<RecurringItem>> watchForMonth(YearMonth month);

  /// The live item [id]; null when it does not exist or was deleted.
  Future<RecurringItem?> findById(String id);

  /// Creates an active expense item.
  ///
  /// Throws [RecurringItemInvalid], [RecurringCategoryNotFound],
  /// [RecurringCategoryNotExpense] or [RecurringCategoryArchived].
  Future<RecurringItem> create(RecurringItemInput input);

  /// Replaces the fields of the item [id] with [input]; whether it is
  /// active does not change. Months already paid keep their payment.
  ///
  /// Same failures as [create], plus [RecurringItemNotFound]. An archived
  /// category is kept if it does not change.
  Future<RecurringItem> update(String id, RecurringItemInput input);

  /// Stops the item [id] from applying to any month. Does nothing if it was
  /// already paused. Throws [RecurringItemNotFound].
  Future<void> pause(String id);

  /// Makes the paused item [id] apply again. Does nothing if it was already
  /// active. Throws [RecurringItemNotFound].
  Future<void> resume(String id);

  /// Soft deletes the item [id]. Its payments stay in the transactions.
  /// Throws [RecurringItemNotFound].
  Future<void> delete(String id);
}
