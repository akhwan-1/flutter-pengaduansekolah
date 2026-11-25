import 'dart:async';

import 'package:http/http.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Mengubah exception apa pun menjadi pesan yang aman ditampilkan ke user.
String friendlyError(Object e) {
  if (e is AuthException) return e.message;
  if (e is PostgrestException) return e.message;
  if (e is StorageException) return e.message;
  if (e is FunctionException) {
    final data = e.details;
    if (data is Map && data['error'] != null) return data['error'].toString();
    return 'Terjadi kesalahan pada server. Coba lagi.';
  }
  if (e is ClientException || e is TimeoutException) {
    return 'Tidak ada koneksi internet. Periksa jaringan Anda.';
  }
  if (e is Exception) {
    final s = e.toString();
    return s.startsWith('Exception: ') ? s.substring(11) : s;
  }
  return 'Terjadi kesalahan. Coba lagi.';
}
