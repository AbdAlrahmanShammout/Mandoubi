/// A district that belongs to one governorate.
class Area {
  const Area({
    required this.id,
    required this.name,
    required this.governorateId,
  });

  final int id;
  final String name;
  final int governorateId;
}
