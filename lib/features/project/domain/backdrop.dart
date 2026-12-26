/// The named background colours of both studios. Saved by name, so never rename one.
enum Backdrop {
  violet('Violet'),
  lavender('Lavender'),
  white('White'),
  night('Night'),
  lilac('Lilac');

  const Backdrop(this.label);

  final String label;
}
