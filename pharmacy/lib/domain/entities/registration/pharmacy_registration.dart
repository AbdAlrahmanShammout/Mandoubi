/// Fields a pharmacy sends when it asks for an account.
class PharmacyRegistration {
  const PharmacyRegistration({
    required this.name,
    required this.licenseHolderName,
    required this.governorateId,
    required this.areaId,
    required this.addressDetail,
    required this.mobileNumber,
    required this.password,
  });

  final String name;
  final String licenseHolderName;
  final int governorateId;
  final int areaId;
  final String addressDetail;
  final String mobileNumber;
  final String password;
}
