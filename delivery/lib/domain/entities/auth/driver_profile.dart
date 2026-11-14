/// The signed-in driver, limited to `GET /driver/auth/me`.
///
/// That response has no display name. The name lives on the admin driver record.
class DriverProfile {
  const DriverProfile({
    required this.id,
    required this.role,
    required this.mobileNumber,
    required this.status,
  });

  final int id;
  final String role;
  final String mobileNumber;
  final String status;

  bool get isActive => status == 'ACTIVE';
}
