// ARCH-101: a receiver that only ends in "dio" (audio, radio, studio) is not a Dio client
import 'package:flutter/widgets.dart';

class PlayerWidget extends StatelessWidget {
  const PlayerWidget({super.key, this.audio, this.myRadio, this.apiDio, this.apidio, this.studio_dio, this.dio});
  final dynamic audio, myRadio, apiDio, apidio, studio_dio, dio;

  void save(String id) {
    audio.download(id);
    myRadio.get(id);
  }

  void leak(String id) {
    dio.get('/tracks/$id');
    apiDio.delete('/tracks/$id');
    apidio.post('/tracks/$id');
    studio_dio.get('/tracks/$id');
  }

  @override
  Widget build(BuildContext context) => const SizedBox();
}
