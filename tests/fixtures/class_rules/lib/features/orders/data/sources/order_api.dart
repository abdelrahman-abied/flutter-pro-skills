import 'package:dio/dio.dart';

class OrderApi {
  const OrderApi({required this.dio});

  final Dio dio;

  Future<List<Object?>> fetchOrders() async {
    final response = await dio.get<List<Object?>>('/orders');
    return response.data ?? const [];
  }
}
