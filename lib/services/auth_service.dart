import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class AuthService {
  static final _auth = FirebaseAuth.instance;
  static final _firestore = FirebaseFirestore.instance;
  static final _googleSignIn = GoogleSignIn();

  static User? get currentUser => _auth.currentUser;
  static Stream<User?> get authStateChanges => _auth.authStateChanges();

  static Future<UserCredential?> signInWithGoogle() async {
    final googleUser = await _googleSignIn.signIn();
    if (googleUser == null) return null;

    final googleAuth = await googleUser.authentication;
    final credential = GoogleAuthProvider.credential(
      accessToken: googleAuth.accessToken,
      idToken: googleAuth.idToken,
    );
    final userCred = await _auth.signInWithCredential(credential);

    if (userCred.additionalUserInfo?.isNewUser == true) {
      await _createUserDoc(userCred.user!);
    }
    return userCred;
  }

  static Future<UserCredential> signInWithEmail(String email, String password) async {
    return await _auth.signInWithEmailAndPassword(email: email, password: password);
  }

  static Future<UserCredential> registerWithEmail({
    required String email,
    required String password,
    required String displayName,
    required String university,
    required String department,
    required String grade,
    String phone = '',
  }) async {
    final userCred = await _auth.createUserWithEmailAndPassword(email: email, password: password);
    await userCred.user!.updateDisplayName(displayName);
    await _createUserDoc(userCred.user!,
        university: university, department: department, grade: grade, phone: phone);
    return userCred;
  }

  // ── E-posta doğrulama ──

  /// Hesabı oluşturup doğrulama linkini gönderir.
  /// Önceki denemeden kalan yarım hesap varsa onu kullanır.
  /// Adres zaten doğrulanmışsa link göndermez ve `true` döner.
  static Future<bool> sendEmailVerification({
    required String email,
    required String password,
  }) async {
    try {
      final cred = await _auth.createUserWithEmailAndPassword(
          email: email, password: password);
      await cred.user?.sendEmailVerification();
      return false;
    } on FirebaseAuthException catch (e) {
      if (e.code != 'email-already-in-use') rethrow;

      // Önceki denemeden kalmış olabilir — aynı şifreyle gir
      final cred = await _auth.signInWithEmailAndPassword(
          email: email, password: password);
      final user = cred.user;
      if (user == null) rethrow;

      // Profili tamamlanmışsa bu gerçek bir hesap, yeniden kaydedilemez
      final doc = await _firestore.collection('users').doc(user.uid).get();
      if (doc.exists) {
        await _auth.signOut();
        rethrow;
      }

      // Profilsiz hesap: yarım kalan kayıt, kaldığı yerden devam et
      if (user.emailVerified) return true;
      await user.sendEmailVerification();
      return false;
    }
  }

  /// Firebase'den güncel durumu çekip e-postanın doğrulanıp doğrulanmadığını söyler.
  static Future<bool> refreshEmailVerified() async {
    final user = _auth.currentUser;
    if (user == null) return false;

    await user.reload();
    if (_auth.currentUser?.emailVerified ?? false) return true;

    // reload() bazen önbellekteki token yüzünden güncellenmiyor — zorla tazele
    try {
      await user.getIdToken(true);
      await _auth.currentUser?.reload();
    } on FirebaseAuthException {
      return false;
    }
    return _auth.currentUser?.emailVerified ?? false;
  }

  /// Doğrulanmış hesaba profil bilgilerini yazar (kaydı tamamlar).
  static Future<void> completeRegistration({
    required String displayName,
    required String university,
    required String department,
    required String grade,
    String phone = '',
  }) async {
    final user = currentUser;
    if (user == null) {
      throw FirebaseAuthException(
          code: 'no-current-user', message: 'Oturum bulunamadı.');
    }
    await user.updateDisplayName(displayName);
    await _createUserDoc(user,
        university: university,
        department: department,
        grade: grade,
        phone: phone);
  }

  static Future<void> _createUserDoc(User user, {
    String university = '',
    String department = '',
    String grade = '',
    String phone = '',
  }) async {
    try {
      await _firestore.collection('users').doc(user.uid).set({
        'displayName': user.displayName ?? '',
        'email': user.email ?? '',
        'university': university,
        'department': department,
        'grade': grade,
        'phone': phone,
        'phoneVerified': false,
        'createdAt': FieldValue.serverTimestamp(),
      });
    } catch (_) {}
  }

  // ── Phone Auth ──

  static Future<void> sendOtp({
    required String phone,
    required void Function(String verificationId) onCodeSent,
    required void Function(String error) onError,
    void Function(PhoneAuthCredential)? onAutoVerified,
  }) async {
    await _auth.verifyPhoneNumber(
      phoneNumber: phone,
      verificationCompleted: (credential) => onAutoVerified?.call(credential),
      verificationFailed: (e) {
        final msg = switch (e.code) {
          'invalid-phone-number' => 'Geçersiz telefon numarası.',
          'too-many-requests' => 'Çok fazla deneme. Lütfen bekle.',
          _ => e.message ?? 'Doğrulama başarısız.',
        };
        onError(msg);
      },
      codeSent: (verificationId, _) => onCodeSent(verificationId),
      codeAutoRetrievalTimeout: (_) {},
      timeout: const Duration(seconds: 60),
    );
  }

  static Future<void> verifyOtpAndLinkPhone({
    required String verificationId,
    required String smsCode,
  }) async {
    final credential = PhoneAuthProvider.credential(
        verificationId: verificationId, smsCode: smsCode);
    await _auth.currentUser?.linkWithCredential(credential);
    final uid = currentUser?.uid;
    if (uid != null) {
      await _firestore
          .collection('users')
          .doc(uid)
          .update({'phoneVerified': true});
    }
  }

  static Future<void> verifyOtpAndResetPassword({
    required String verificationId,
    required String smsCode,
    required String newPassword,
  }) async {
    final credential = PhoneAuthProvider.credential(
        verificationId: verificationId, smsCode: smsCode);
    final result = await _auth.signInWithCredential(credential);
    await result.user?.updatePassword(newPassword);
  }

  static Future<void> updateUserInfo({
    required String university,
    required String department,
    required String grade,
  }) async {
    final uid = currentUser?.uid;
    if (uid == null) return;
    await _firestore.collection('users').doc(uid).update({
      'university': university,
      'department': department,
      'grade': grade,
    });
  }

  static Future<Map<String, dynamic>?> getUserData() async {
    final uid = currentUser?.uid;
    if (uid == null) return null;
    final doc = await _firestore.collection('users').doc(uid).get();
    return doc.data();
  }

  static Future<void> sendPasswordReset(String email) async {
    await _auth.sendPasswordResetEmail(email: email);
  }

  static Future<void> changePassword(String currentPassword, String newPassword) async {
    final user = currentUser;
    if (user == null || user.email == null) return;
    final cred = EmailAuthProvider.credential(email: user.email!, password: currentPassword);
    await user.reauthenticateWithCredential(cred);
    await user.updatePassword(newPassword);
  }

  static bool get isEmailUser =>
      currentUser?.providerData.any((p) => p.providerId == 'password') ?? false;

  static Future<void> signOut() async {
    await _googleSignIn.signOut();
    await _auth.signOut();
  }

  static Future<void> deleteAccount() async {
    final user = currentUser;
    if (user == null) return;
    final uid = user.uid;

    // Alt koleksiyonlar üst belge silinince otomatik silinmez —
    // önce hepsini tek batch ile temizle
    final batch = _firestore.batch();
    for (final sub in ['exams', 'notes', 'dersler']) {
      final snap = await _firestore
          .collection('users')
          .doc(uid)
          .collection(sub)
          .get();
      for (final doc in snap.docs) {
        batch.delete(doc.reference);
      }
    }
    batch.delete(_firestore.collection('users').doc(uid));
    await batch.commit();

    try {
      await user.delete();
    } on FirebaseAuthException catch (e) {
      if (e.code != 'requires-recent-login') rethrow;
      // Oturum eski — Google kullanıcısını yeniden doğrulayıp tekrar dene
      final isGoogle =
          user.providerData.any((p) => p.providerId == 'google.com');
      if (!isGoogle) rethrow;
      final googleUser = await _googleSignIn.signIn();
      if (googleUser == null) rethrow;
      final googleAuth = await googleUser.authentication;
      final credential = GoogleAuthProvider.credential(
        accessToken: googleAuth.accessToken,
        idToken: googleAuth.idToken,
      );
      await user.reauthenticateWithCredential(credential);
      await user.delete();
    }
    await _googleSignIn.signOut();
  }
}
