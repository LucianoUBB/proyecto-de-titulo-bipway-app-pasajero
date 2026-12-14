class ApiConfig {
  // Servidor universitario via proxy (strip /inter-ruta -> backend :8010).
  // HTTPS obligatorio: Android bloquea HTTP plano con targetSdk 36.
  static const String baseUrl = 'https://parra.chillan.ubiobio.cl/inter-ruta';

  // HMAC-SHA256 secret para firmar QRs (debe coincidir con backend .env)
  static const String qrHmacSecret = '94adc3ae1db58faf4ef60e2f7b7617c1025d112861594ece6516b4889f51d094';
  static const int qrExpirationSeconds = 60;
}
