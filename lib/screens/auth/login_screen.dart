import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../services/auth/auth_service.dart';
import '../../core/config/app_config.dart';
import '../../core/constants/app_colors.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({Key? key}) : super(key: key);

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  bool _showPhoneForm = false;
  bool _showOTPForm = false;
  bool _loading = false;
  String _error = '';

  final _phoneController = TextEditingController();
  final _otpController = TextEditingController();

  @override
  void dispose() {
    _phoneController.dispose();
    _otpController.dispose();
    super.dispose();
  }

  Future<void> _googleSignIn() async {
    setState(() { _loading = true; _error = ''; });
    final auth = context.read<AuthService>();
    final result = await auth.signInWithGoogle();
    if (mounted && result == null) {
      setState(() {
        _loading = false;
        _error = 'Google sign-in was cancelled or failed. Please try again.';
      });
    }
    // On success, _AppGate will automatically redirect via auth stream
  }

  Future<void> _sendOTP() async {
    final phone = _phoneController.text.trim();
    if (phone.length < 10) {
      setState(() => _error = 'Please enter a valid 10-digit mobile number.');
      return;
    }
    setState(() { _loading = true; _error = ''; });
    final auth = context.read<AuthService>();
    await auth.sendOTP(
      phoneNumber: '+91$phone',
      onCodeSent: () {
        if (mounted) {
          setState(() {
            _loading = false;
            _showOTPForm = true;
          });
        }
      },
      onError: (e) {
        if (mounted) setState(() { _loading = false; _error = e; });
      },
    );
  }

  Future<void> _verifyOTP() async {
    final otp = _otpController.text.trim();
    if (otp.length != 6) {
      setState(() => _error = 'Please enter the 6-digit OTP sent to your phone.');
      return;
    }
    setState(() { _loading = true; _error = ''; });
    final auth = context.read<AuthService>();
    final result = await auth.verifyOTP(otp);
    if (mounted && result == null) {
      setState(() { _loading = false; _error = 'Invalid OTP. Please try again.'; });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.darkBg,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 40),

              // ── Branding ──
              Center(
                child: Container(
                  width: 80,
                  height: 80,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: AppColors.accentMint, width: 2),
                  ),
                  child: const Icon(Icons.speed_rounded,
                      size: 40, color: AppColors.accentMint),
                ),
              ),
              const SizedBox(height: 20),
              const Center(
                child: Text('Vehicle Health Score',
                    style: TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 22,
                        fontWeight: FontWeight.bold)),
              ),
              const Center(
                child: Text('Sign in to get started',
                    style: TextStyle(
                        color: AppColors.textSecondary, fontSize: 14)),
              ),
              const SizedBox(height: 48),

              // ── Error ──
              if (_error.isNotEmpty) ...[
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.red.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: Colors.red.shade400),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.error_outline, color: Colors.redAccent, size: 18),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(_error,
                            style: const TextStyle(color: Colors.redAccent, fontSize: 13)),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
              ],

              // ── Google Sign-In ──
              if (!_showPhoneForm && !_showOTPForm) ...[
                _buildGoogleButton(),
                const SizedBox(height: 20),
                Row(children: const [
                  Expanded(child: Divider(color: AppColors.divider)),
                  Padding(
                    padding: EdgeInsets.symmetric(horizontal: 12),
                    child: Text('or', style: TextStyle(color: AppColors.textSecondary)),
                  ),
                  Expanded(child: Divider(color: AppColors.divider)),
                ]),
                const SizedBox(height: 20),
                _buildPhoneButton(),
                if (AppConfig.isTestingBuild) ...[
                  const SizedBox(height: 16),
                  OutlinedButton.icon(
                    onPressed: _loading
                        ? null
                        : () => context.read<AuthService>().enableMockGuest(),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(double.infinity, 50),
                      side: BorderSide(color: AppColors.warningAmber.withOpacity(0.65)),
                      backgroundColor: AppColors.warningAmber.withOpacity(0.08),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    icon: const Icon(
                      Icons.science_rounded,
                      color: AppColors.warningAmber,
                      size: 18,
                    ),
                    label: const Text(
                      'Continue as Guest (Testing Build)',
                      style: TextStyle(
                        color: AppColors.warningAmber,
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ],

              // ── Phone Number Form ──
              if (_showPhoneForm && !_showOTPForm) ...[
                const Text('Mobile Number',
                    style: TextStyle(color: AppColors.textSecondary, fontSize: 13)),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 16),
                      decoration: BoxDecoration(
                        color: AppColors.cardBgLight,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppColors.divider),
                      ),
                      child: const Text('+91',
                          style: TextStyle(
                              color: AppColors.textPrimary,
                              fontWeight: FontWeight.bold)),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                        controller: _phoneController,
                        keyboardType: TextInputType.phone,
                        maxLength: 10,
                        style: const TextStyle(color: AppColors.textPrimary),
                        decoration: InputDecoration(
                          hintText: '98765 43210',
                          hintStyle:
                              const TextStyle(color: AppColors.textSecondary),
                          filled: true,
                          fillColor: AppColors.cardBgLight,
                          counterText: '',
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: const BorderSide(color: AppColors.divider),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: const BorderSide(color: AppColors.divider),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide:
                                const BorderSide(color: AppColors.accentMint),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                _buildPrimaryButton(
                  label: 'Send OTP',
                  icon: Icons.sms_rounded,
                  onTap: _sendOTP,
                ),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    TextButton(
                      onPressed: () => setState(() { _showPhoneForm = false; _error = ''; }),
                      child: const Text('← Back',
                          style: TextStyle(color: AppColors.textSecondary)),
                    ),
                    if (AppConfig.isTestingBuild)
                      TextButton(
                        onPressed: () {
                          context.read<AuthService>().enableMockGuest();
                        },
                        child: const Text('Guest Bypass',
                            style: TextStyle(color: AppColors.accentMint, decoration: TextDecoration.underline)),
                      ),
                  ],
                ),
              ],

              // ── OTP Form ──
              if (_showOTPForm) ...[
                Text(
                  'Enter OTP sent to +91 ${_phoneController.text}',
                  style: const TextStyle(
                      color: AppColors.textSecondary, fontSize: 14),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: _otpController,
                  keyboardType: TextInputType.number,
                  maxLength: 6,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 24,
                      letterSpacing: 8,
                      fontWeight: FontWeight.bold),
                  decoration: InputDecoration(
                    hintText: '------',
                    hintStyle: const TextStyle(color: AppColors.textSecondary),
                    counterText: '',
                    filled: true,
                    fillColor: AppColors.cardBgLight,
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(color: AppColors.divider)),
                    focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide:
                            const BorderSide(color: AppColors.accentMint)),
                  ),
                ),
                const SizedBox(height: 20),
                _buildPrimaryButton(
                  label: 'Verify OTP',
                  icon: Icons.verified_rounded,
                  onTap: _verifyOTP,
                ),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Text("Didn't receive OTP? ",
                        style: TextStyle(color: AppColors.textSecondary)),
                    GestureDetector(
                      onTap: _sendOTP,
                      child: const Text('Resend',
                          style: TextStyle(
                              color: AppColors.accentMint,
                              fontWeight: FontWeight.bold)),
                    ),
                  ],
                ),
              ],

              if (_loading) ...[
                const SizedBox(height: 24),
                const Center(
                  child: CircularProgressIndicator(
                    valueColor:
                        AlwaysStoppedAnimation<Color>(AppColors.accentMint),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildGoogleButton() {
    return GestureDetector(
      onTap: _loading ? null : _googleSignIn,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Image.network(
              'https://developers.google.com/identity/images/g-logo.png',
              width: 22,
              height: 22,
              errorBuilder: (_, __, ___) =>
                  const Icon(Icons.g_mobiledata, size: 22, color: Colors.red),
            ),
            const SizedBox(width: 12),
            const Text(
              'Continue with Google',
              style: TextStyle(
                  color: Colors.black87,
                  fontSize: 16,
                  fontWeight: FontWeight.w600),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPhoneButton() {
    return GestureDetector(
      onTap: () => setState(() { _showPhoneForm = true; _error = ''; }),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 16),
        decoration: BoxDecoration(
          color: AppColors.cardBgLight,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.divider),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: const [
            Icon(Icons.phone_android_rounded,
                size: 22, color: AppColors.accentMint),
            SizedBox(width: 12),
            Text(
              'Continue with Phone Number',
              style: TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 16,
                  fontWeight: FontWeight.w600),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPrimaryButton({
    required String label,
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: _loading ? null : onTap,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 16),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [AppColors.accentMint, Color(0xFF00B8A9)],
          ),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: Colors.black87, size: 20),
            const SizedBox(width: 10),
            Text(label,
                style: const TextStyle(
                    color: Colors.black87,
                    fontSize: 16,
                    fontWeight: FontWeight.bold)),
          ],
        ),
      ),
    );
  }
}
