/// Whether the admin team is interested in an owner. Unset owners have no value.
enum OwnerInterest {
  interested('interested'),
  notInterested('not_interested');

  const OwnerInterest(this.value);

  /// Value stored on the owner's user document.
  final String value;

  static OwnerInterest? fromValue(String? value) {
    for (final interest in values) {
      if (interest.value == value) return interest;
    }
    return null;
  }
}
