// ARCH-101: a receiver that only ends in "dio" (audio, radio, studio) is not a Dio client
import 'package:flutter/widgets.dart';

class PlayerWidget extends StatelessWidget {
  const PlayerWidget({super.key, required this.audio, required this.radio, required this.apiDio, required this.dio});
  final dynamic audio, radio, apiDio, dio;

  void save(String id) {
    audio.download(id);
    radio.get(id);
  }

  void leak(String id) {
    dio.get('/tracks/$id');
    apiDio.delete('/tracks/$id');
  }

  @override
  Widget build(BuildContext context) => const SizedBox();
}
