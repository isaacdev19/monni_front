/// Icons a category can have.
///
/// The database stores [name]. The UI maps each value to a glyph and a tone
/// from the design system.
enum CategoryIcon {
  /// Shopping cart.
  cart,

  /// Coffee cup.
  coffee,

  /// Car.
  car,

  /// House.
  house,

  /// Lightning bolt.
  bolt,

  /// Wi-Fi signal.
  wifi,

  /// Heart.
  heart,

  /// Open book.
  book,

  /// Banknote, for salaries.
  banknote,

  /// Laptop, for freelance work.
  laptop,

  /// Wallet, for other incomes.
  wallet,

  /// Receipt. Also the fallback for unknown keys.
  receipt,

  /// Arrow pointing down: the generic income icon. Default incomes used it
  /// before banknote, laptop and wallet; it stays so those rows still load.
  arrowDown;

  /// The icon stored as [key], or [receipt] when the key is unknown (for
  /// example, one written by a newer app version).
  static CategoryIcon fromKey(String key) {
    for (final icon in values) {
      if (icon.name == key) return icon;
    }
    return receipt;
  }
}
