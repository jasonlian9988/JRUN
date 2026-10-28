/// The 13 states and 3 federal territories of Malaysia.
///
/// Kept as a constant list (not a Firestore collection) because it never
/// changes. `code` is the value stored in `events.stateCode`.
class MalaysiaState {
  const MalaysiaState(this.code, this.name);

  final String code;
  final String name;
}

const List<MalaysiaState> malaysiaStates = [
  MalaysiaState('JHR', 'Johor'),
  MalaysiaState('KDH', 'Kedah'),
  MalaysiaState('KTN', 'Kelantan'),
  MalaysiaState('KUL', 'Kuala Lumpur'),
  MalaysiaState('LBN', 'Labuan'),
  MalaysiaState('MLK', 'Melaka'),
  MalaysiaState('NSN', 'Negeri Sembilan'),
  MalaysiaState('PHG', 'Pahang'),
  MalaysiaState('PNG', 'Penang'),
  MalaysiaState('PRK', 'Perak'),
  MalaysiaState('PLS', 'Perlis'),
  MalaysiaState('PJY', 'Putrajaya'),
  MalaysiaState('SBH', 'Sabah'),
  MalaysiaState('SWK', 'Sarawak'),
  MalaysiaState('SGR', 'Selangor'),
  MalaysiaState('TRG', 'Terengganu'),
];

/// Display name for a state code; unknown codes are shown as-is.
String stateNameFor(String code) {
  for (final s in malaysiaStates) {
    if (s.code == code) return s.name;
  }
  return code;
}
