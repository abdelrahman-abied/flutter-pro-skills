import '../sources/order_api.dart';

class OrderRepository {
  const OrderRepository({required this.api});

  final OrderApi api;

  Future<List<Object?>> load() => api.fetchOrders(); // ERR-004: DioException reaches the caller
}
