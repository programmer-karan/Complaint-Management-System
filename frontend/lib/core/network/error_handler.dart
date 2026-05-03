import 'package:cms/core/network/result.dart';
import 'package:flutter/material.dart';

class ErrorHandler {
  static void handle(BuildContext context, Result result) {
    if (result is Failure) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(result.message), backgroundColor: Colors.red),
      );
    }
  }
}
