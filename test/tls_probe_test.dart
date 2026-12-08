import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;

void main() {
  test('production API TLS is accepted on this Android device', () async {
    final response = await http.get(
      Uri.parse('https://backend-9x7p.onrender.com/api/'),
    );
    expect(response.statusCode, isNot(0));
  });
}
