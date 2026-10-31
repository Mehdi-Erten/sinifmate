/// ŞABLON DOSYA — doğrudan kullanılmaz.
///
/// Kurulum:
///   1. Bu dosyayı aynı klasöre `secrets.dart` adıyla kopyalayın.
///   2. Aşağıdaki yer tutucuyu gerçek anahtarla değiştirin.
///
/// `secrets.dart` git'e gönderilmez, bu yüzden projeyi her yeni makineye
/// kurduğunuzda bu adımı tekrarlamanız gerekir.
class Secrets {
  const Secrets._();

  /// console.groq.com → API Keys adresinden ücretsiz alınır.
  static const groqApiKey = 'BURAYA_GROQ_ANAHTARINI_YAPISTIR';
}
