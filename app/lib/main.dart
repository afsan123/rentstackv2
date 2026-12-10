import 'package:flutter/material.dart';

void main() => runApp(const RentStackApp());

class RentStackApp extends StatelessWidget {
  const RentStackApp({super.key});

  @override
  Widget build(BuildContext context) =>
      const MaterialApp(home: Scaffold(body: Center(child: Text('RentStack'))));
}
