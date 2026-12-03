/// «noviembre 2026» → «Noviembre 2026». Month names come lowercase from
/// the date format; the screens show them with a capital.
String capitalized(String text) =>
    text.isEmpty ? text : text[0].toUpperCase() + text.substring(1);
