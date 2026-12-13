/// Floors a pharmacy order must exceed in one of the two currencies.
class OrderMinimum {
  const OrderMinimum({required this.minimumSyp, required this.minimumUsd});

  final String minimumSyp;
  final String minimumUsd;
}
