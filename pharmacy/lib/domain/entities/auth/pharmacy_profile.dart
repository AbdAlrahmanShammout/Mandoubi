/// The signed-in pharmacy, limited to what this app is allowed to show.
class PharmacyProfile {
  const PharmacyProfile({
    required this.id,
    required this.name,
    required this.mobileNumber,
    required this.address,
    required this.status,
  });

  final int id;
  final String name;
  final String mobileNumber;
  final String address;
  final String status;

  bool get isActive => status == 'ACTIVE';
}
